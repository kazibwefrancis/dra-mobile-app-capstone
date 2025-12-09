-- Enhanced Donations Table Schema for Production
-- Run this in your Supabase SQL Editor AFTER running supabase_schema.sql

-- Add new columns for enhanced donation tracking
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS donor_name TEXT;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS donor_type TEXT DEFAULT 'individual'; -- 'individual' or 'organization'
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS donor_contact TEXT;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS food_category TEXT; -- 'vegetables', 'fruits', 'prepared_meals', etc.
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS expiry_date TIMESTAMPTZ;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS pickup_contact_name TEXT;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS pickup_contact_phone TEXT;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS pickup_address TEXT;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS destination_address TEXT;
ALTER TABLE public.donations ADD COLUMN IF NOT EXISTS is_tracked BOOLEAN DEFAULT FALSE;

-- Add index for faster queries on donor_id and status
CREATE INDEX IF NOT EXISTS idx_donations_donor_status ON public.donations(donor_id, status);
CREATE INDEX IF NOT EXISTS idx_donations_created_desc ON public.donations(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_donations_tracked ON public.donations(is_tracked) WHERE is_tracked = true;

-- Update RLS policies for donations
DROP POLICY IF EXISTS "Public donations are viewable by all" ON public.donations;
DROP POLICY IF EXISTS "Users can create donations" ON public.donations;
DROP POLICY IF EXISTS "Donors can update their own donations" ON public.donations;
DROP POLICY IF EXISTS "Donors can delete their own donations" ON public.donations;

-- New RLS policies
CREATE POLICY "Public donations viewable by all" ON public.donations
  FOR SELECT USING (
    visibility = 'public' 
    OR donor_id = auth.uid() 
    OR receiver_id = auth.uid()
    OR status IN ('available', 'requested')
  );

CREATE POLICY "Authenticated users can create donations" ON public.donations
  FOR INSERT WITH CHECK (
    auth.uid() = donor_id AND
    auth.role() = 'authenticated'
  );

CREATE POLICY "Donors can update own donations" ON public.donations
  FOR UPDATE USING (donor_id = auth.uid())
  WITH CHECK (donor_id = auth.uid());

CREATE POLICY "Donors can delete own donations if not accepted" ON public.donations
  FOR DELETE USING (
    donor_id = auth.uid() AND 
    status IN ('available', 'cancelled')
  );

-- Function to get user's donation history
CREATE OR REPLACE FUNCTION public.get_user_donations(user_id UUID)
RETURNS SETOF public.donations AS $$
BEGIN
  RETURN QUERY
  SELECT * FROM public.donations
  WHERE donor_id = user_id
  ORDER BY created_at DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.get_user_donations(UUID) TO authenticated;

COMMENT ON COLUMN public.donations.donor_name IS 'Name of the donor (individual or organization)';
COMMENT ON COLUMN public.donations.donor_type IS 'Type of donor: individual or organization';
COMMENT ON COLUMN public.donations.food_category IS 'Category of food being donated';
COMMENT ON COLUMN public.donations.expiry_date IS 'Expiry date of the food items';
COMMENT ON COLUMN public.donations.is_tracked IS 'Whether this donation is being actively tracked for pickup';
