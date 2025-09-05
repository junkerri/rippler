-- Complete database setup for Rippler
-- Run this in your Supabase SQL Editor

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Create custom types
CREATE TYPE user_role AS ENUM ('admin', 'user');
CREATE TYPE business_status AS ENUM ('pending', 'active', 'inactive');
CREATE TYPE ripple_status AS ENUM ('pending', 'approved', 'rejected', 'deleted');

-- Create users table (extends Supabase auth.users)
CREATE TABLE public.users (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT NOT NULL,
    role user_role DEFAULT 'user' NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create cities table
CREATE TABLE public.cities (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL,
    state TEXT NOT NULL,
    country TEXT NOT NULL DEFAULT 'US',
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create regions table (with PostGIS polygon)
CREATE TABLE public.regions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL,
    city_id UUID REFERENCES public.cities(id) ON DELETE CASCADE NOT NULL,
    polygon GEOMETRY(POLYGON, 4326) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create categories table
CREATE TABLE public.categories (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL,
    slug TEXT UNIQUE NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create businesses table
CREATE TABLE public.businesses (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL,
    slug TEXT UNIQUE NOT NULL,
    address TEXT NOT NULL,
    city_id UUID REFERENCES public.cities(id) ON DELETE CASCADE NOT NULL,
    region_id UUID REFERENCES public.regions(id) ON DELETE CASCADE NOT NULL,
    category_id UUID REFERENCES public.categories(id) ON DELETE CASCADE NOT NULL,
    phone TEXT,
    website TEXT,
    point GEOMETRY(POINT, 4326) NOT NULL,
    is_chain_excluded BOOLEAN DEFAULT FALSE NOT NULL,
    location_count_metro INTEGER DEFAULT 0 NOT NULL,
    created_by UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    status business_status DEFAULT 'pending' NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create ripples table
CREATE TABLE public.ripples (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    business_id UUID REFERENCES public.businesses(id) ON DELETE CASCADE NOT NULL,
    purchase_date DATE NOT NULL,
    amount_cents INTEGER CHECK (amount_cents >= 0 AND amount_cents <= 500000),
    currency TEXT DEFAULT 'USD' NOT NULL,
    proof_path TEXT,
    notes TEXT,
    status ripple_status DEFAULT 'pending' NOT NULL,
    reviewer_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMPTZ,
    rejection_reason TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create business_photos table
CREATE TABLE public.business_photos (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    business_id UUID REFERENCES public.businesses(id) ON DELETE CASCADE NOT NULL,
    url TEXT NOT NULL,
    alt_text TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create limits table for rate limiting
CREATE TABLE public.limits (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL UNIQUE,
    ripple_count_daily INTEGER DEFAULT 0 NOT NULL,
    ripple_count_weekly INTEGER DEFAULT 0 NOT NULL,
    last_daily_reset TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    last_weekly_reset TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Create metrics_daily table for aggregations
CREATE TABLE public.metrics_daily (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    city_id UUID REFERENCES public.cities(id) ON DELETE CASCADE NOT NULL,
    date DATE NOT NULL,
    ripple_count INTEGER DEFAULT 0 NOT NULL,
    total_amount_cents BIGINT DEFAULT 0 NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    UNIQUE(city_id, date)
);

-- Create business_stats materialized view
CREATE MATERIALIZED VIEW public.business_stats AS
SELECT 
    b.id as business_id,
    COUNT(r.id) as ripple_count,
    COALESCE(SUM(r.amount_cents), 0) as total_amount_cents,
    MAX(r.created_at) as last_ripple_at
FROM public.businesses b
LEFT JOIN public.ripples r ON b.id = r.business_id AND r.status = 'approved'
WHERE b.status = 'active'
GROUP BY b.id;

-- Create indexes for performance
CREATE INDEX idx_businesses_city_id ON public.businesses(city_id);
CREATE INDEX idx_businesses_region_id ON public.businesses(region_id);
CREATE INDEX idx_businesses_category_id ON public.businesses(category_id);
CREATE INDEX idx_businesses_status ON public.businesses(status);
CREATE INDEX idx_businesses_point ON public.businesses USING GIST(point);
CREATE INDEX idx_businesses_slug ON public.businesses(slug);

CREATE INDEX idx_ripples_user_id ON public.ripples(user_id);
CREATE INDEX idx_ripples_business_id ON public.ripples(business_id);
CREATE INDEX idx_ripples_status ON public.ripples(status);
CREATE INDEX idx_ripples_purchase_date ON public.ripples(purchase_date);

CREATE INDEX idx_regions_city_id ON public.regions(city_id);
CREATE INDEX idx_regions_polygon ON public.regions USING GIST(polygon);

CREATE INDEX idx_metrics_daily_city_date ON public.metrics_daily(city_id, date);

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Add updated_at triggers
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_businesses_updated_at BEFORE UPDATE ON public.businesses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_ripples_updated_at BEFORE UPDATE ON public.ripples
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_limits_updated_at BEFORE UPDATE ON public.limits
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Create function to refresh business_stats materialized view
CREATE OR REPLACE FUNCTION refresh_business_stats()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW public.business_stats;
END;
$$ LANGUAGE plpgsql;

-- Create function to check if user can create ripple (rate limiting)
CREATE OR REPLACE FUNCTION can_create_ripple(user_uuid UUID)
RETURNS BOOLEAN AS $$
DECLARE
    user_limits RECORD;
    daily_count INTEGER;
    weekly_count INTEGER;
BEGIN
    -- Get or create user limits
    SELECT * INTO user_limits FROM public.limits WHERE user_id = user_uuid;
    
    IF user_limits IS NULL THEN
        INSERT INTO public.limits (user_id) VALUES (user_uuid);
        SELECT * INTO user_limits FROM public.limits WHERE user_id = user_uuid;
    END IF;
    
    -- Check if daily reset is needed
    IF user_limits.last_daily_reset < CURRENT_DATE THEN
        UPDATE public.limits 
        SET ripple_count_daily = 0, last_daily_reset = CURRENT_DATE
        WHERE user_id = user_uuid;
        daily_count := 0;
    ELSE
        daily_count := user_limits.ripple_count_daily;
    END IF;
    
    -- Check if weekly reset is needed
    IF user_limits.last_weekly_reset < CURRENT_DATE - INTERVAL '7 days' THEN
        UPDATE public.limits 
        SET ripple_count_weekly = 0, last_weekly_reset = CURRENT_DATE
        WHERE user_id = user_uuid;
        weekly_count := 0;
    ELSE
        weekly_count := user_limits.ripple_count_weekly;
    END IF;
    
    -- Check rate limits (3 daily, 15 weekly)
    RETURN daily_count < 3 AND weekly_count < 15;
END;
$$ LANGUAGE plpgsql;

-- Create function to increment ripple count
CREATE OR REPLACE FUNCTION increment_ripple_count(user_uuid UUID)
RETURNS void AS $$
BEGIN
    UPDATE public.limits 
    SET 
        ripple_count_daily = ripple_count_daily + 1,
        ripple_count_weekly = ripple_count_weekly + 1,
        updated_at = NOW()
    WHERE user_id = user_uuid;
END;
$$ LANGUAGE plpgsql;

-- Enable Row Level Security
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.regions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ripples ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.metrics_daily ENABLE ROW LEVEL SECURITY;

-- Users table policies
CREATE POLICY "Users can view their own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admins can view all users" ON public.users
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Cities table policies (public read)
CREATE POLICY "Anyone can view cities" ON public.cities
    FOR SELECT USING (true);

CREATE POLICY "Only admins can modify cities" ON public.cities
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Regions table policies (public read)
CREATE POLICY "Anyone can view regions" ON public.regions
    FOR SELECT USING (true);

CREATE POLICY "Only admins can modify regions" ON public.regions
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Categories table policies (public read)
CREATE POLICY "Anyone can view categories" ON public.categories
    FOR SELECT USING (true);

CREATE POLICY "Only admins can modify categories" ON public.categories
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Businesses table policies
CREATE POLICY "Anyone can view active businesses" ON public.businesses
    FOR SELECT USING (status = 'active');

CREATE POLICY "Users can view their own created businesses" ON public.businesses
    FOR SELECT USING (created_by = auth.uid());

CREATE POLICY "Authenticated users can create businesses" ON public.businesses
    FOR INSERT WITH CHECK (auth.uid() IS NOT NULL AND created_by = auth.uid());

CREATE POLICY "Only admins can modify businesses" ON public.businesses
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

CREATE POLICY "Only admins can delete businesses" ON public.businesses
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Ripples table policies (most restrictive)
CREATE POLICY "Users can view their own ripples" ON public.ripples
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Admins can view all ripples" ON public.ripples
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

CREATE POLICY "Users can create ripples" ON public.ripples
    FOR INSERT WITH CHECK (
        auth.uid() IS NOT NULL 
        AND user_id = auth.uid()
        AND can_create_ripple(auth.uid())
    );

CREATE POLICY "Users can update their own pending ripples" ON public.ripples
    FOR UPDATE USING (
        user_id = auth.uid() 
        AND status = 'pending'
    );

CREATE POLICY "Admins can update any ripple" ON public.ripples
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

CREATE POLICY "Users can soft delete their own ripples" ON public.ripples
    FOR UPDATE USING (
        user_id = auth.uid() 
        AND status IN ('pending', 'rejected')
    );

-- Business photos table policies (public read)
CREATE POLICY "Anyone can view business photos" ON public.business_photos
    FOR SELECT USING (true);

CREATE POLICY "Only admins can modify business photos" ON public.business_photos
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Limits table policies (users can only see their own)
CREATE POLICY "Users can view their own limits" ON public.limits
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can update their own limits" ON public.limits
    FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Admins can view all limits" ON public.limits
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Metrics daily table policies (public read for active cities)
CREATE POLICY "Anyone can view metrics" ON public.metrics_daily
    FOR SELECT USING (true);

CREATE POLICY "Only admins can modify metrics" ON public.metrics_daily
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.users 
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Create function to handle user creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (id, email, role)
    VALUES (NEW.id, NEW.email, 'user');
    
    -- Initialize rate limits
    INSERT INTO public.limits (user_id)
    VALUES (NEW.id);
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for new user creation
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Create function to handle ripple creation
CREATE OR REPLACE FUNCTION public.handle_ripple_created()
RETURNS TRIGGER AS $$
BEGIN
    -- Increment user's ripple count
    PERFORM increment_ripple_count(NEW.user_id);
    
    -- Update metrics for the day
    INSERT INTO public.metrics_daily (city_id, date, ripple_count, total_amount_cents)
    SELECT 
        b.city_id,
        CURRENT_DATE,
        1,
        COALESCE(NEW.amount_cents, 0)
    FROM public.businesses b
    WHERE b.id = NEW.business_id
    ON CONFLICT (city_id, date)
    DO UPDATE SET
        ripple_count = metrics_daily.ripple_count + 1,
        total_amount_cents = metrics_daily.total_amount_cents + COALESCE(NEW.amount_cents, 0);
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for ripple creation
CREATE TRIGGER on_ripple_created
    AFTER INSERT ON public.ripples
    FOR EACH ROW EXECUTE FUNCTION public.handle_ripple_created();

-- Create function to handle ripple approval
CREATE OR REPLACE FUNCTION public.handle_ripple_approved()
RETURNS TRIGGER AS $$
BEGIN
    -- Only process if status changed to approved
    IF OLD.status != 'approved' AND NEW.status = 'approved' THEN
        -- Refresh business stats
        PERFORM refresh_business_stats();
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for ripple approval
CREATE TRIGGER on_ripple_approved
    AFTER UPDATE ON public.ripples
    FOR EACH ROW EXECUTE FUNCTION public.handle_ripple_approved();

-- Seed cities
INSERT INTO public.cities (id, name, state, country) VALUES
    ('550e8400-e29b-41d4-a716-446655440001', 'Austin', 'Texas', 'US'),
    ('550e8400-e29b-41d4-a716-446655440002', 'Dallas', 'Texas', 'US'),
    ('550e8400-e29b-41d4-a716-446655440003', 'Houston', 'Texas', 'US'),
    ('550e8400-e29b-41d4-a716-446655440004', 'Chicago', 'Illinois', 'US'),
    ('550e8400-e29b-41d4-a716-446655440005', 'New York', 'New York', 'US');

-- Seed Austin regions (simplified polygons for demo)
INSERT INTO public.regions (id, name, city_id, polygon) VALUES
    ('650e8400-e29b-41d4-a716-446655440001', 'North Austin', '550e8400-e29b-41d4-a716-446655440001', 
     ST_GeomFromText('POLYGON((-97.8 30.4, -97.6 30.4, -97.6 30.5, -97.8 30.5, -97.8 30.4))', 4326)),
    ('650e8400-e29b-41d4-a716-446655440002', 'South Austin', '550e8400-e29b-41d4-a716-446655440001', 
     ST_GeomFromText('POLYGON((-97.8 30.1, -97.6 30.1, -97.6 30.3, -97.8 30.3, -97.8 30.1))', 4326)),
    ('650e8400-e29b-41d4-a716-446655440003', 'East Austin', '550e8400-e29b-41d4-a716-446655440001', 
     ST_GeomFromText('POLYGON((-97.6 30.1, -97.4 30.1, -97.4 30.5, -97.6 30.5, -97.6 30.1))', 4326)),
    ('650e8400-e29b-41d4-a716-446655440004', 'West Austin', '550e8400-e29b-41d4-a716-446655440001', 
     ST_GeomFromText('POLYGON((-97.8 30.1, -97.6 30.1, -97.6 30.5, -97.8 30.5, -97.8 30.1))', 4326)),
    ('650e8400-e29b-41d4-a716-446655440005', 'Central Austin', '550e8400-e29b-41d4-a716-446655440001', 
     ST_GeomFromText('POLYGON((-97.75 30.25, -97.65 30.25, -97.65 30.35, -97.75 30.35, -97.75 30.25))', 4326));

-- Seed categories
INSERT INTO public.categories (id, name, slug) VALUES
    ('750e8400-e29b-41d4-a716-446655440001', 'Food & Drink', 'food-drink'),
    ('750e8400-e29b-41d4-a716-446655440002', 'Retail', 'retail'),
    ('750e8400-e29b-41d4-a716-446655440003', 'Beauty & Wellness', 'beauty-wellness'),
    ('750e8400-e29b-41d4-a716-446655440004', 'Home Services', 'home-services'),
    ('750e8400-e29b-41d4-a716-446655440005', 'Professional Services', 'professional-services'),
    ('750e8400-e29b-41d4-a716-446655440006', 'Arts & Culture', 'arts-culture'),
    ('750e8400-e29b-41d4-a716-446655440007', 'Health', 'health'),
    ('750e8400-e29b-41d4-a716-446655440008', 'Fitness', 'fitness'),
    ('750e8400-e29b-41d4-a716-446655440009', 'Education', 'education'),
    ('750e8400-e29b-41d4-a716-446655440010', 'Pets', 'pets'),
    ('750e8400-e29b-41d4-a716-446655440011', 'Automotive', 'automotive'),
    ('750e8400-e29b-41d4-a716-446655440012', 'Nonprofit', 'nonprofit'),
    ('750e8400-e29b-41d4-a716-446655440013', 'Other', 'other');

-- Create a sample admin user (this would normally be done through Supabase Auth)
INSERT INTO public.users (id, email, role) VALUES
    ('850e8400-e29b-41d4-a716-446655440001', 'admin@rippler.com', 'admin');

-- Initialize metrics for Austin with zero values
INSERT INTO public.metrics_daily (city_id, date, ripple_count, total_amount_cents) VALUES
    ('550e8400-e29b-41d4-a716-446655440001', CURRENT_DATE, 0, 0);
