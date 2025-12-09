-- DRA-UG Supabase Database Schema
-- Execute this SQL in your Supabase SQL Editor

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Create enum types
CREATE TYPE user_role AS ENUM ('donor_individual', 'donor_company', 'receiver', 'volunteer', 'admin');
CREATE TYPE donation_status AS ENUM ('available', 'requested', 'in_transit', 'completed', 'cancelled', 'expired');
CREATE TYPE pickup_status AS ENUM ('pending', 'assigned', 'in_progress', 'picked', 'delivered', 'cancelled');
CREATE TYPE storage_condition AS ENUM ('frozen', 'refrigerated', 'room_temp', 'hot');
CREATE TYPE notification_type AS ENUM ('donation_created', 'pickup_assigned', 'pickup_location', 'pickup_status', 'organization_verified', 'message_system');

-- Users table (extends Supabase auth.users)
CREATE TABLE public.users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  role user_role NOT NULL DEFAULT 'donor_individual',
  org_name TEXT,
  phone TEXT,
  avatar_url TEXT,
  email_verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Organizations table
CREATE TABLE public.organizations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT, -- 'food_bank', 'charity', 'restaurant', 'farm', etc.
  registration_number TEXT,
  address TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  contact_person TEXT,
  contact_email TEXT,
  contact_phone TEXT,
  verification_doc_url TEXT,
  is_verified BOOLEAN DEFAULT FALSE,
  verified_at TIMESTAMPTZ,
  verified_by UUID REFERENCES public.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Donations table
CREATE TABLE public.donations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  donor_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
  receiver_id UUID REFERENCES public.users(id),
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  quantity_est_kg DOUBLE PRECISION NOT NULL,
  storage_condition storage_condition NOT NULL,
  pickup_window_from TIMESTAMPTZ NOT NULL,
  pickup_window_to TIMESTAMPTZ NOT NULL,
  location GEOGRAPHY(POINT) NOT NULL,
  location_name TEXT,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  photos TEXT[] DEFAULT '{}',
  visibility TEXT DEFAULT 'public', -- 'public' or 'private'
  status donation_status DEFAULT 'available',
  client_id UUID, -- For idempotency
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Pickups table
CREATE TABLE public.pickups (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  donation_id UUID REFERENCES public.donations(id) ON DELETE CASCADE,
  org_id UUID REFERENCES public.organizations(id),
  driver_id UUID REFERENCES public.users(id),
  status pickup_status DEFAULT 'pending',
  pickup_time TIMESTAMPTZ,
  delivery_time TIMESTAMPTZ,
  pickup_photo_url TEXT,
  delivery_photo_url TEXT,
  pickup_staff_name TEXT,
  delivery_staff_name TEXT,
  notes TEXT,
  driver_location GEOGRAPHY(POINT),
  driver_latitude DOUBLE PRECISION,
  driver_longitude DOUBLE PRECISION,
  driver_bearing DOUBLE PRECISION,
  driver_speed DOUBLE PRECISION,
  location_updated_at TIMESTAMPTZ,
  client_id UUID, -- For idempotency
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Notifications table
CREATE TABLE public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
  type notification_type NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  data JSONB, -- Additional data (donation_id, pickup_id, etc.)
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create indexes for better query performance
CREATE INDEX idx_users_email ON public.users(email);
CREATE INDEX idx_users_role ON public.users(role);
CREATE INDEX idx_organizations_user_id ON public.organizations(user_id);
CREATE INDEX idx_organizations_is_verified ON public.organizations(is_verified);
CREATE INDEX idx_donations_donor_id ON public.donations(donor_id);
CREATE INDEX idx_donations_receiver_id ON public.donations(receiver_id);
CREATE INDEX idx_donations_status ON public.donations(status);
CREATE INDEX idx_donations_location ON public.donations USING GIST(location);
CREATE INDEX idx_donations_created_at ON public.donations(created_at DESC);
CREATE INDEX idx_pickups_donation_id ON public.pickups(donation_id);
CREATE INDEX idx_pickups_org_id ON public.pickups(org_id);
CREATE INDEX idx_pickups_driver_id ON public.pickups(driver_id);
CREATE INDEX idx_pickups_status ON public.pickups(status);
CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at DESC);

-- Create spatial index for location-based queries
CREATE INDEX idx_donations_geography ON public.donations USING GIST(location);

-- Enable Row Level Security (RLS)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.donations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pickups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- RLS Policies for users table
CREATE POLICY "Users can view all profiles" ON public.users
  FOR SELECT USING (true);

CREATE POLICY "Users can update own profile" ON public.users
  FOR UPDATE USING (auth.uid() = id);

-- RLS Policies for organizations table
CREATE POLICY "Anyone can view verified organizations" ON public.organizations
  FOR SELECT USING (is_verified = true OR user_id = auth.uid());

CREATE POLICY "Users can create their own organization" ON public.organizations
  FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "Users can update their own organization" ON public.organizations
  FOR UPDATE USING (user_id = auth.uid());

-- RLS Policies for donations table
CREATE POLICY "Public donations are viewable by all" ON public.donations
  FOR SELECT USING (
    visibility = 'public' 
    OR donor_id = auth.uid() 
    OR receiver_id = auth.uid()
  );

CREATE POLICY "Users can create donations" ON public.donations
  FOR INSERT WITH CHECK (donor_id = auth.uid());

CREATE POLICY "Donors can update their own donations" ON public.donations
  FOR UPDATE USING (donor_id = auth.uid());

CREATE POLICY "Donors can delete their own donations" ON public.donations
  FOR DELETE USING (donor_id = auth.uid());

-- RLS Policies for pickups table
CREATE POLICY "Users can view their related pickups" ON public.pickups
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.donations 
      WHERE donations.id = pickups.donation_id 
      AND (donations.donor_id = auth.uid() OR donations.receiver_id = auth.uid())
    )
    OR driver_id = auth.uid()
  );

CREATE POLICY "Receivers can create pickups" ON public.pickups
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE users.id = auth.uid() 
      AND users.role = 'receiver'
    )
  );

CREATE POLICY "Drivers and receivers can update pickups" ON public.pickups
  FOR UPDATE USING (driver_id = auth.uid() OR org_id IN (
    SELECT id FROM public.organizations WHERE user_id = auth.uid()
  ));

-- RLS Policies for notifications table
CREATE POLICY "Users can view their own notifications" ON public.notifications
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can update their own notifications" ON public.notifications
  FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Users can delete their own notifications" ON public.notifications
  FOR DELETE USING (user_id = auth.uid());

-- Create function to automatically create user profile after signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, role)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1)),
    COALESCE((NEW.raw_user_meta_data->>'role')::user_role, 'donor_individual')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to create user profile on signup
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add updated_at triggers to all tables
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_organizations_updated_at BEFORE UPDATE ON public.organizations
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_donations_updated_at BEFORE UPDATE ON public.donations
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_pickups_updated_at BEFORE UPDATE ON public.pickups
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- Function to find nearby donations (using PostGIS)
CREATE OR REPLACE FUNCTION public.get_nearby_donations(
  user_lat DOUBLE PRECISION,
  user_lng DOUBLE PRECISION,
  radius_km DOUBLE PRECISION DEFAULT 10,
  donation_status donation_status DEFAULT 'available'
)
RETURNS TABLE (
  id UUID,
  donor_id UUID,
  title TEXT,
  description TEXT,
  quantity_est_kg DOUBLE PRECISION,
  storage_condition storage_condition,
  pickup_window_from TIMESTAMPTZ,
  pickup_window_to TIMESTAMPTZ,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  location_name TEXT,
  photos TEXT[],
  status donation_status,
  distance_km DOUBLE PRECISION,
  created_at TIMESTAMPTZ
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    d.id,
    d.donor_id,
    d.title,
    d.description,
    d.quantity_est_kg,
    d.storage_condition,
    d.pickup_window_from,
    d.pickup_window_to,
    d.latitude,
    d.longitude,
    d.location_name,
    d.photos,
    d.status,
    (ST_Distance(
      d.location,
      ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography
    ) / 1000)::DOUBLE PRECISION AS distance_km,
    d.created_at
  FROM public.donations d
  WHERE 
    d.status = donation_status
    AND d.visibility = 'public'
    AND ST_DWithin(
      d.location,
      ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography,
      radius_km * 1000
    )
  ORDER BY distance_km ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create storage buckets (run these in Supabase Dashboard > Storage)
-- INSERT INTO storage.buckets (id, name, public) VALUES ('donation-photos', 'donation-photos', true);
-- INSERT INTO storage.buckets (id, name, public) VALUES ('pickup-photos', 'pickup-photos', true);
-- INSERT INTO storage.buckets (id, name, public) VALUES ('verification-docs', 'verification-docs', false);

-- Storage policies (execute after creating buckets)
-- CREATE POLICY "Anyone can view donation photos" ON storage.objects FOR SELECT USING (bucket_id = 'donation-photos');
-- CREATE POLICY "Authenticated users can upload donation photos" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'donation-photos' AND auth.role() = 'authenticated');
-- CREATE POLICY "Users can update their own donation photos" ON storage.objects FOR UPDATE USING (bucket_id = 'donation-photos' AND auth.uid()::text = owner);
-- CREATE POLICY "Anyone can view pickup photos" ON storage.objects FOR SELECT USING (bucket_id = 'pickup-photos');
-- CREATE POLICY "Authenticated users can upload pickup photos" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'pickup-photos' AND auth.role() = 'authenticated');
-- CREATE POLICY "Only admins can view verification docs" ON storage.objects FOR SELECT USING (bucket_id = 'verification-docs' AND auth.uid() IN (SELECT id FROM public.users WHERE role = 'admin'));
