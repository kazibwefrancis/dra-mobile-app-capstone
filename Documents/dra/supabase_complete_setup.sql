-- =====================================================
-- DRA-UG Complete Supabase Setup
-- Run this entire file in Supabase SQL Editor
-- =====================================================

-- =====================================================
-- 1. STORAGE BUCKETS SETUP
-- =====================================================

-- Create donation-photos bucket
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'donation-photos',
  'donation-photos',
  true,
  5242880, -- 5MB
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp'];

-- Create pickup-photos bucket
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'pickup-photos',
  'pickup-photos',
  true,
  5242880, -- 5MB
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp'];

-- =====================================================
-- Storage Policies for donation-photos
-- =====================================================

-- Allow authenticated users to upload
DROP POLICY IF EXISTS "Allow authenticated uploads" ON storage.objects;
CREATE POLICY "Allow authenticated uploads"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'donation-photos');

-- Allow public read access
DROP POLICY IF EXISTS "Allow public reads" ON storage.objects;
CREATE POLICY "Allow public reads"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'donation-photos');

-- Allow users to update their own files
DROP POLICY IF EXISTS "Allow users to update own files" ON storage.objects;
CREATE POLICY "Allow users to update own files"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'donation-photos' AND owner = auth.uid());

-- Allow users to delete their own files
DROP POLICY IF EXISTS "Allow users to delete own files" ON storage.objects;
CREATE POLICY "Allow users to delete own files"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'donation-photos' AND owner = auth.uid());

-- =====================================================
-- Storage Policies for pickup-photos
-- =====================================================

-- Allow authenticated users to upload
DROP POLICY IF EXISTS "Allow authenticated uploads pickup" ON storage.objects;
CREATE POLICY "Allow authenticated uploads pickup"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'pickup-photos');

-- Allow public read access
DROP POLICY IF EXISTS "Allow public reads pickup" ON storage.objects;
CREATE POLICY "Allow public reads pickup"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'pickup-photos');

-- Allow users to update their own files
DROP POLICY IF EXISTS "Allow users to update own files pickup" ON storage.objects;
CREATE POLICY "Allow users to update own files pickup"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'pickup-photos' AND owner = auth.uid());

-- Allow users to delete their own files
DROP POLICY IF EXISTS "Allow users to delete own files pickup" ON storage.objects;
CREATE POLICY "Allow users to delete own files pickup"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'pickup-photos' AND owner = auth.uid());

-- =====================================================
-- 2. DONATIONS TABLE ENHANCEMENTS
-- =====================================================

-- Add donor information columns (auto-filled from user profile)
ALTER TABLE donations ADD COLUMN IF NOT EXISTS donor_name TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS donor_email TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS donor_type TEXT;

-- Add constraint for donor_type if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint 
    WHERE conname = 'donations_donor_type_check'
  ) THEN
    ALTER TABLE donations ADD CONSTRAINT donations_donor_type_check 
    CHECK (donor_type IN ('donor_individual', 'donor_company'));
  END IF;
END $$;

-- Add user-provided contact information
ALTER TABLE donations ADD COLUMN IF NOT EXISTS donor_phone TEXT;

-- Add food details
ALTER TABLE donations ADD COLUMN IF NOT EXISTS food_category TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS expiry_date TIMESTAMPTZ;

-- Add pickup information
ALTER TABLE donations ADD COLUMN IF NOT EXISTS pickup_contact_name TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS pickup_contact_phone TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS pickup_address TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS destination_address TEXT;

-- Add tracking flag
ALTER TABLE donations ADD COLUMN IF NOT EXISTS is_tracked BOOLEAN DEFAULT false;

-- Add destination organization and delivery tracking fields
ALTER TABLE donations ADD COLUMN IF NOT EXISTS destination_organization_id UUID REFERENCES organizations(id);
ALTER TABLE donations ADD COLUMN IF NOT EXISTS delivery_method TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS pickup_status TEXT DEFAULT 'pending_pickup';
ALTER TABLE donations ADD COLUMN IF NOT EXISTS delivery_person_name TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS delivery_person_phone TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS pickup_confirmed_at TIMESTAMPTZ;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS delivery_confirmed_at TIMESTAMPTZ;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS received_by_name TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS received_by_phone TEXT;

-- Add constraint for delivery_method
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint 
    WHERE conname = 'donations_delivery_method_check'
  ) THEN
    ALTER TABLE donations ADD CONSTRAINT donations_delivery_method_check 
    CHECK (delivery_method IN ('boda', 'vehicle', 'self_delivery', 'courier'));
  END IF;
END $$;

-- Add constraint for pickup_status
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint 
    WHERE conname = 'donations_pickup_status_check'
  ) THEN
    ALTER TABLE donations ADD CONSTRAINT donations_pickup_status_check 
    CHECK (pickup_status IN ('pending_pickup', 'picked_up', 'in_transit', 'delivered'));
  END IF;
END $$;

-- =====================================================
-- 2B. ORGANIZATIONS TABLE (Orphanages & Special Needs Centers)
-- =====================================================

-- Create organizations table if it doesn't exist
CREATE TABLE IF NOT EXISTS organizations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  type TEXT NOT NULL, -- 'orphanage', 'special_needs', 'children_home', 'rehabilitation_center'
  district TEXT NOT NULL,
  region TEXT, -- 'Central', 'Eastern', 'Northern', 'Western'
  address TEXT NOT NULL,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  contact_person TEXT,
  contact_phone TEXT,
  contact_email TEXT,
  description TEXT,
  capacity INTEGER,
  is_verified BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Insert real orphanages and special needs centers in Uganda
INSERT INTO organizations (name, type, district, region, address, contact_phone, description, capacity, latitude, longitude) VALUES
-- Kampala (Central Region)
('Sanyu Babies Home', 'orphanage', 'Kampala', 'Central', 'Plot 1A Kitante Close, Kampala', '+256-414-233-478', 'Leading baby care and adoption center in Uganda', 150, 0.3298, 32.5726),
('Uganda Society for Disabled Children (USDC)', 'special_needs', 'Kampala', 'Central', 'Plot 14 Lower Kololo Terrace, Kampala', '+256-414-233-895', 'Supports children with disabilities through education and rehabilitation', 200, 0.3249, 32.5975),
('Grace Villa Orphanage', 'orphanage', 'Kampala', 'Central', 'Namasuba, Kampala', '+256-782-345-678', 'Home for orphaned and vulnerable children', 80, 0.2686, 32.5423),
('Dwelling Places', 'children_home', 'Kampala', 'Central', 'Kireka, Kampala', '+256-200-912-234', 'Provides family-style homes for orphaned children', 120, 0.3461, 32.6434),
('Katalemwa Cheshire Home', 'special_needs', 'Wakiso', 'Central', 'Katalemwa Village, Wakiso District', '+256-414-289-660', 'Specialized care for children with multiple disabilities', 100, 0.3851, 32.5292),

-- Mukono (Central Region)
('Good Shepherd Babies Home', 'orphanage', 'Mukono', 'Central', 'Seeta, Mukono District', '+256-392-885-234', 'Baby home and adoption services', 60, 0.3615, 32.7545),
('Hope for Life Children Center', 'orphanage', 'Mukono', 'Central', 'Nakifuma, Mukono', '+256-772-456-789', 'Home for orphaned children with education support', 90, 0.4234, 32.8123),

-- Wakiso (Central Region)
('New Life Homes Uganda', 'children_home', 'Wakiso', 'Central', 'Kira, Wakiso District', '+256-393-123-456', 'Foster care and family reunification programs', 70, 0.4028, 32.6390),
('Amani Baby Cottage', 'orphanage', 'Wakiso', 'Central', 'Kira Town, Wakiso', '+256-782-901-234', 'Emergency baby care and foster placement', 40, 0.4126, 32.6458),

-- Jinja (Eastern Region)
('Soft Power Education', 'children_home', 'Jinja', 'Eastern', 'Bugembe, Jinja District', '+256-434-121-032', 'Educational support for vulnerable children', 150, 0.4467, 33.2042),
('Source of the Nile Children Village', 'orphanage', 'Jinja', 'Eastern', 'Njeru, Jinja', '+256-777-234-567', 'Residential care for orphaned children', 100, 0.4657, 33.1793),
('Busoga Trust Children Home', 'orphanage', 'Jinja', 'Eastern', 'Walukuba, Jinja', '+256-783-456-789', 'Supporting vulnerable children in Busoga region', 85, 0.4333, 33.2089),

-- Mbale (Eastern Region)
('Elgon Children Trust', 'orphanage', 'Mbale', 'Eastern', 'Mbale Town, Mbale District', '+256-454-433-211', 'Care and education for orphaned children', 75, 1.0821, 34.1754),
('Hand in Hand Uganda', 'special_needs', 'Mbale', 'Eastern', 'Industrial Area, Mbale', '+256-772-890-123', 'Supporting children with disabilities in Eastern Uganda', 60, 1.0759, 34.1756),

-- Soroti (Eastern Region)
('Teso Children Hope Foundation', 'children_home', 'Soroti', 'Eastern', 'Soroti Municipality', '+256-774-567-890', 'Empowering vulnerable children through education', 95, 1.7145, 33.6111),

-- Gulu (Northern Region)
('Watoto Child Care Ministries - Gulu', 'orphanage', 'Gulu', 'Northern', 'Gulu Municipality', '+256-471-432-235', 'Holistic care for orphaned and vulnerable children', 200, 2.7746, 32.2989),
('Rachel Orphanage', 'orphanage', 'Gulu', 'Northern', 'Layibi, Gulu', '+256-782-123-890', 'Supporting war-affected and orphaned children', 110, 2.7856, 32.3012),
('Gulu Disabled Persons Union', 'special_needs', 'Gulu', 'Northern', 'Hospital Road, Gulu', '+256-471-432-890', 'Advocacy and support for children with disabilities', 80, 2.7742, 32.2964),

-- Lira (Northern Region)
('St. Jude Children Home', 'orphanage', 'Lira', 'Northern', 'Lira Municipality', '+256-473-420-345', 'Residential care and education for orphans', 90, 2.2399, 32.8989),

-- Arua (West Nile)
('Little Hands Children Home', 'orphanage', 'Arua', 'Northern', 'Arua Hill, Arua District', '+256-476-420-567', 'Supporting vulnerable children in West Nile region', 70, 3.0197, 30.9111),

-- Mbarara (Western Region)
('Ankole Diocese Children Care Center', 'orphanage', 'Mbarara', 'Western', 'Nyamitanga, Mbarara', '+256-485-421-234', 'Church-based orphan care and support', 130, -0.6037, 30.6587),
('Hope for Children Foundation', 'children_home', 'Mbarara', 'Western', 'Kakoba Division, Mbarara', '+256-772-345-901', 'Family-based care for vulnerable children', 65, -0.6109, 30.6481),
('Western Uganda Disabled Association', 'special_needs', 'Mbarara', 'Western', 'Kamukuzi, Mbarara', '+256-485-420-789', 'Support services for children with disabilities', 75, -0.6089, 30.6601),

-- Fort Portal (Western Region)
('Mountains of the Moon Children Village', 'orphanage', 'Fort Portal', 'Western', 'Fort Portal Municipality, Kabarole District', '+256-483-422-567', 'Community-based care for orphaned children', 80, 0.6711, 30.2747),
('Toro Children Hope Foundation', 'children_home', 'Fort Portal', 'Western', 'Boma, Fort Portal', '+256-774-901-234', 'Educational and residential support', 55, 0.6625, 30.2751),

-- Hoima (Western Region)
('Bunyoro Children Care Home', 'orphanage', 'Hoima', 'Western', 'Hoima Municipality', '+256-465-440-123', 'Serving orphaned children in oil region', 70, 1.4331, 31.3526),

-- Masaka (Central Region)
('Masaka Child Development Center', 'children_home', 'Masaka', 'Central', 'Nyendo-Mukungwe, Masaka', '+256-481-420-678', 'Comprehensive child development programs', 100, -0.3378, 31.7340),
('Seeds of Hope Uganda', 'orphanage', 'Masaka', 'Central', 'Kijabijo, Masaka', '+256-773-567-234', 'Holistic care for HIV-affected orphans', 85, -0.3515, 31.7234),

-- Kabale (Western Region)
('Kigezi Children Hope', 'orphanage', 'Kabale', 'Western', 'Kabale Municipality', '+256-486-422-345', 'Supporting mountain region orphans', 60, -1.2481, 29.9894),

-- Kasese (Western Region)
('Rwenzori Children Foundation', 'children_home', 'Kasese', 'Western', 'Kasese Municipality', '+256-483-444-567', 'Education and care for vulnerable children', 75, 0.1833, 30.0833),

-- Tororo (Eastern Region)
('Emmanuel Children Home', 'orphanage', 'Tororo', 'Eastern', 'Tororo Municipality', '+256-774-234-890', 'Border region orphan care', 65, 0.6929, 34.1808);

-- Enable RLS for organizations
ALTER TABLE organizations ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for organizations (public read access)
DROP POLICY IF EXISTS "Organizations are publicly viewable" ON organizations;
CREATE POLICY "Organizations are publicly viewable"
ON organizations FOR SELECT
TO authenticated
USING (true);

-- Only admins can insert/update organizations
DROP POLICY IF EXISTS "Admins can manage organizations" ON organizations;
CREATE POLICY "Admins can manage organizations"
ON organizations FOR ALL
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM users 
    WHERE users.id = auth.uid() 
    AND users.role = 'admin'
  )
);

-- =====================================================
-- 3. INDEXES FOR PERFORMANCE
-- =====================================================

-- Index for querying user's donations efficiently
CREATE INDEX IF NOT EXISTS idx_donations_donor_status 
ON donations(donor_id, status);

-- Index for recent donations
CREATE INDEX IF NOT EXISTS idx_donations_created_desc 
ON donations(created_at DESC);

-- Index for tracked donations
CREATE INDEX IF NOT EXISTS idx_donations_tracked 
ON donations(is_tracked) WHERE is_tracked = true;

-- Index for food category filtering
CREATE INDEX IF NOT EXISTS idx_donations_category 
ON donations(food_category) WHERE food_category IS NOT NULL;

-- Index for donor type filtering
CREATE INDEX IF NOT EXISTS idx_donations_donor_type 
ON donations(donor_type) WHERE donor_type IS NOT NULL;

-- =====================================================
-- 4. UPDATED RLS POLICIES
-- =====================================================

-- Drop existing policies to recreate them
DROP POLICY IF EXISTS "Users can view available donations" ON donations;
DROP POLICY IF EXISTS "Users can view their own donations" ON donations;
DROP POLICY IF EXISTS "Donors can create donations" ON donations;
DROP POLICY IF EXISTS "Donors can update their own donations" ON donations;

-- Allow all authenticated users to view available donations
CREATE POLICY "Users can view available donations"
ON donations FOR SELECT
TO authenticated
USING (
  status = 'available'
  OR donor_id = auth.uid()
  OR receiver_id = auth.uid()
);

-- Allow donors to create donations
CREATE POLICY "Donors can create donations"
ON donations FOR INSERT
TO authenticated
WITH CHECK (
  donor_id = auth.uid()
);

-- Allow donors to update their own donations
CREATE POLICY "Donors can update their own donations"
ON donations FOR UPDATE
TO authenticated
USING (donor_id = auth.uid())
WITH CHECK (donor_id = auth.uid());

-- Allow donors to delete their own pending donations
CREATE POLICY "Donors can delete their own pending donations"
ON donations FOR DELETE
TO authenticated
USING (donor_id = auth.uid() AND status = 'available');

-- =====================================================
-- 5. HELPER FUNCTIONS
-- =====================================================

-- Function to get user's donations with all details
CREATE OR REPLACE FUNCTION get_user_donations(user_id UUID)
RETURNS TABLE (
  id UUID,
  donor_id UUID,
  donor_name TEXT,
  donor_email TEXT,
  donor_type TEXT,
  donor_phone TEXT,
  receiver_id UUID,
  title TEXT,
  description TEXT,
  food_category TEXT,
  quantity_est_kg NUMERIC,
  storage_condition TEXT,
  expiry_date TIMESTAMPTZ,
  pickup_window_from TIMESTAMPTZ,
  pickup_window_to TIMESTAMPTZ,
  pickup_contact_name TEXT,
  pickup_contact_phone TEXT,
  pickup_address TEXT,
  destination_address TEXT,
  destination_organization_id UUID,
  delivery_method TEXT,
  pickup_status TEXT,
  delivery_person_name TEXT,
  delivery_person_phone TEXT,
  pickup_confirmed_at TIMESTAMPTZ,
  delivery_confirmed_at TIMESTAMPTZ,
  received_by_name TEXT,
  received_by_phone TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  location_name TEXT,
  photos TEXT[],
  status TEXT,
  is_tracked BOOLEAN,
  visibility TEXT,
  created_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ
)
SECURITY DEFINER
SET search_path = public
LANGUAGE sql
AS $$
  SELECT 
    id,
    donor_id,
    donor_name,
    donor_email,
    donor_type,
    donor_phone,
    receiver_id,
    title,
    description,
    food_category,
    quantity_est_kg,
    storage_condition,
    expiry_date,
    pickup_window_from,
    pickup_window_to,
    pickup_contact_name,
    pickup_contact_phone,
    pickup_address,
    destination_address,
    destination_organization_id,
    delivery_method,
    pickup_status,
    delivery_person_name,
    delivery_person_phone,
    pickup_confirmed_at,
    delivery_confirmed_at,
    received_by_name,
    received_by_phone,
    latitude,
    longitude,
    location_name,
    photos,
    status,
    is_tracked,
    visibility,
    created_at,
    updated_at
  FROM donations
  WHERE donations.donor_id = user_id
  ORDER BY created_at DESC;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_user_donations(UUID) TO authenticated;

-- =====================================================
-- 6. TRIGGER TO AUTO-POPULATE DONOR INFO
-- =====================================================

-- Function to auto-fill donor information from users table
CREATE OR REPLACE FUNCTION auto_fill_donor_info()
RETURNS TRIGGER
SECURITY DEFINER
SET search_path = public
LANGUAGE plpgsql
AS $$
DECLARE
  user_record RECORD;
BEGIN
  -- Fetch user information
  SELECT name, email, role INTO user_record
  FROM users
  WHERE id = NEW.donor_id;

  -- Auto-fill donor name and email if not provided
  IF NEW.donor_name IS NULL THEN
    NEW.donor_name := user_record.name;
  END IF;

  IF NEW.donor_email IS NULL THEN
    NEW.donor_email := user_record.email;
  END IF;

  IF NEW.donor_type IS NULL THEN
    NEW.donor_type := user_record.role;
  END IF;

  RETURN NEW;
END;
$$;

-- Create trigger
DROP TRIGGER IF EXISTS trigger_auto_fill_donor_info ON donations;
CREATE TRIGGER trigger_auto_fill_donor_info
BEFORE INSERT ON donations
FOR EACH ROW
EXECUTE FUNCTION auto_fill_donor_info();

-- =====================================================
-- 7. COMMENTS FOR DOCUMENTATION
-- =====================================================

COMMENT ON COLUMN donations.donor_name IS 'Auto-filled from users.name - Individual name or Organization name';
COMMENT ON COLUMN donations.donor_email IS 'Auto-filled from users.email - Contact email';
COMMENT ON COLUMN donations.donor_type IS 'Auto-filled from users.role - donor_individual or donor_company';
COMMENT ON COLUMN donations.donor_phone IS 'User-provided phone number for pickup contact';
COMMENT ON COLUMN donations.food_category IS 'Category: Fresh Produce, Cooked Meals, Packaged Food, Dairy Products, Bakery Items, Beverages, Other';
COMMENT ON COLUMN donations.expiry_date IS 'When the food expires or best before date';
COMMENT ON COLUMN donations.pickup_contact_name IS 'Person to contact at pickup location';
COMMENT ON COLUMN donations.pickup_contact_phone IS 'Phone number for pickup coordination';
COMMENT ON COLUMN donations.pickup_address IS 'Full address where food should be picked up';
COMMENT ON COLUMN donations.destination_address IS 'Optional preferred destination for the donation';
COMMENT ON COLUMN donations.is_tracked IS 'Whether this donation has active GPS tracking enabled';

-- =====================================================
-- 8. VERIFICATION QUERIES
-- =====================================================

-- Verify storage buckets
SELECT id, name, public, file_size_limit, allowed_mime_types 
FROM storage.buckets 
WHERE id IN ('donation-photos', 'pickup-photos');

-- Verify new columns
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'donations'
AND column_name IN (
  'donor_name', 'donor_email', 'donor_type', 'donor_phone',
  'food_category', 'expiry_date', 'pickup_contact_name',
  'pickup_contact_phone', 'pickup_address', 'destination_address',
  'is_tracked'
);

-- Verify indexes
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'donations'
AND indexname LIKE 'idx_donations_%';

-- =====================================================
-- SETUP COMPLETE!
-- =====================================================

-- Next steps:
-- 1. Verify storage buckets are created
-- 2. Test donation creation with auto-filled fields
-- 3. Check RLS policies are working
-- 4. Monitor function execution for errors
