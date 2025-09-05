-- This file is run after migrations to seed the database with initial data
-- It's separate from migrations to allow for easy re-seeding during development

-- Clear existing data (in reverse dependency order)
DELETE FROM public.metrics_daily;
DELETE FROM public.limits;
DELETE FROM public.business_photos;
DELETE FROM public.ripples;
DELETE FROM public.businesses;
DELETE FROM public.categories;
DELETE FROM public.regions;
DELETE FROM public.cities;
DELETE FROM public.users WHERE email != 'admin@rippler.com';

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

-- Initialize metrics for all cities with zero values
INSERT INTO public.metrics_daily (city_id, date, ripple_count, total_amount_cents) 
SELECT id, CURRENT_DATE, 0, 0 FROM public.cities;
