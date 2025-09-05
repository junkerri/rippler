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
