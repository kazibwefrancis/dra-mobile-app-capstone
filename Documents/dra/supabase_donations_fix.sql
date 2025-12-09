-- Fix donations table to support recipient tracking and pickup status

-- Add missing fields to donations table
ALTER TABLE public.donations 
ADD COLUMN IF NOT EXISTS destination_organization_id UUID REFERENCES public.organizations(id),
ADD COLUMN IF NOT EXISTS pickup_status TEXT DEFAULT 'pending_pickup',
ADD COLUMN IF NOT EXISTS total_meals_est INTEGER,
ADD COLUMN IF NOT EXISTS donor_phone TEXT,
ADD COLUMN IF NOT EXISTS pickup_address TEXT,
ADD COLUMN IF NOT EXISTS destination_address TEXT,
ADD COLUMN IF NOT EXISTS pickup_confirmed_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS delivery_confirmed_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS client_id UUID,
ADD COLUMN IF NOT EXISTS donor_type TEXT DEFAULT 'individual',
ADD COLUMN IF NOT EXISTS delivery_method TEXT,
ADD COLUMN IF NOT EXISTS delivery_person_name TEXT,
ADD COLUMN IF NOT EXISTS delivery_person_phone TEXT,
ADD COLUMN IF NOT EXISTS received_by_name TEXT,
ADD COLUMN IF NOT EXISTS received_by_phone TEXT,
ADD COLUMN IF NOT EXISTS received_photo_url TEXT,
ADD COLUMN IF NOT EXISTS received_message TEXT;

-- Create index for better query performance
CREATE INDEX IF NOT EXISTS idx_donations_destination_org ON public.donations(destination_organization_id);
CREATE INDEX IF NOT EXISTS idx_donations_pickup_status ON public.donations(pickup_status);

-- Update existing donations to calculate total_meals_est from quantity_est_kg
-- Assuming 1kg of food = approximately 3-4 meals, we'll use 3 as conservative estimate
UPDATE public.donations 
SET total_meals_est = FLOOR(quantity_est_kg * 3)
WHERE total_meals_est IS NULL;

-- Drop existing function first to avoid return type conflicts
DROP FUNCTION IF EXISTS get_recipient_stats(uuid);

-- Create or replace the recipient stats function with correct field names
CREATE OR REPLACE FUNCTION get_recipient_stats(p_organization_id UUID)
RETURNS TABLE (
  total_donations INTEGER,
  total_meals_received INTEGER,
  pending_donations INTEGER,
  delivered_donations INTEGER,
  total_donors INTEGER
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    COUNT(DISTINCT d.id)::INTEGER AS total_donations,
    COALESCE(SUM(FLOOR(d.quantity_est_kg * 3)), 0)::INTEGER AS total_meals_received,
    COUNT(DISTINCT CASE WHEN d.pickup_status IN ('pending_pickup', 'picked_up', 'in_transit') THEN d.id END)::INTEGER AS pending_donations,
    COUNT(DISTINCT CASE WHEN d.pickup_status = 'delivered' THEN d.id END)::INTEGER AS delivered_donations,
    COUNT(DISTINCT d.donor_id)::INTEGER AS total_donors
  FROM donations d
  WHERE d.destination_organization_id = p_organization_id
    AND d.status != 'cancelled';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop existing policies if they exist to avoid conflicts
DROP POLICY IF EXISTS "Recipients can view donations to their organization" ON public.donations;
DROP POLICY IF EXISTS "Recipients can update pickup status" ON public.donations;
DROP POLICY IF EXISTS "Donors can update pickup status on their donations" ON public.donations;
DROP POLICY IF EXISTS "Donors can update their own donations" ON public.donations;

-- Add RLS policy for recipients to view donations sent to their organization
CREATE POLICY "Recipients can view donations to their organization" 
ON public.donations
FOR SELECT
USING (
  destination_organization_id IN (
    SELECT organization_id 
    FROM profiles 
    WHERE id = auth.uid()
  )
);

-- Add RLS policy for recipients to update pickup status
CREATE POLICY "Recipients can update pickup status" 
ON public.donations
FOR UPDATE
USING (
  destination_organization_id IN (
    SELECT organization_id 
    FROM profiles 
    WHERE id = auth.uid()
  )
)
WITH CHECK (
  destination_organization_id IN (
    SELECT organization_id 
    FROM profiles 
    WHERE id = auth.uid()
  )
);

-- Add RLS policy for donors to update pickup status on their own donations
CREATE POLICY "Donors can update pickup status on their donations"
ON public.donations
FOR UPDATE
USING (auth.uid() = donor_id)
WITH CHECK (auth.uid() = donor_id);

COMMENT ON COLUMN public.donations.destination_organization_id IS 'The organization that will receive this donation';
COMMENT ON COLUMN public.donations.pickup_status IS 'Status of pickup/delivery: pending_pickup, picked_up, in_transit, delivered';
COMMENT ON COLUMN public.donations.total_meals_est IS 'Estimated number of meals (calculated from quantity_est_kg * 3)';
COMMENT ON COLUMN public.donations.client_id IS 'Client-side generated UUID for offline sync';
COMMENT ON COLUMN public.donations.donor_type IS 'Type of donor: individual or organization';
COMMENT ON COLUMN public.donations.delivery_method IS 'Method of delivery: boda, vehicle, self_delivery, courier';
COMMENT ON COLUMN public.donations.delivery_person_name IS 'Name of the person delivering the donation';
COMMENT ON COLUMN public.donations.delivery_person_phone IS 'Phone number of the delivery person';
COMMENT ON COLUMN public.donations.received_by_name IS 'Name of the person who received the donation';
COMMENT ON COLUMN public.donations.received_by_phone IS 'Phone number of the person who received';
COMMENT ON COLUMN public.donations.received_photo_url IS 'Photo URL of received donation';
COMMENT ON COLUMN public.donations.received_message IS 'Thank you message from recipient';
