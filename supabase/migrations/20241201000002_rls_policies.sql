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
