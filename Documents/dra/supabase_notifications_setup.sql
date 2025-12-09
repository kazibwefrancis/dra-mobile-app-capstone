-- =====================================================
-- NOTIFICATIONS & RECIPIENT FEATURES SETUP
-- Add to existing Supabase database
-- =====================================================

-- =====================================================
-- 1. ADD STORAGE BUCKET FOR RECEIVED PHOTOS
-- =====================================================

-- Create received-photos bucket for recipient thank you photos
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'received-photos',
  'received-photos',
  true,
  5242880, -- 5MB
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp'];

-- Storage Policies for received-photos
DROP POLICY IF EXISTS "Allow authenticated uploads to received-photos" ON storage.objects;
CREATE POLICY "Allow authenticated uploads to received-photos"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'received-photos');

DROP POLICY IF EXISTS "Allow public reads from received-photos" ON storage.objects;
CREATE POLICY "Allow public reads from received-photos"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'received-photos');

DROP POLICY IF EXISTS "Allow users to update their received-photos" ON storage.objects;
CREATE POLICY "Allow users to update their received-photos"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'received-photos');

DROP POLICY IF EXISTS "Allow users to delete their received-photos" ON storage.objects;
CREATE POLICY "Allow users to delete their received-photos"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'received-photos');

-- =====================================================
-- 2. UPDATE DONATIONS TABLE
-- =====================================================

-- Add columns for received confirmation
ALTER TABLE donations ADD COLUMN IF NOT EXISTS received_photo_url TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS received_message TEXT;
ALTER TABLE donations ADD COLUMN IF NOT EXISTS total_meals_est INTEGER;

-- Ensure pickup_status column exists (from main schema)
ALTER TABLE donations ADD COLUMN IF NOT EXISTS pickup_status TEXT DEFAULT 'pending_pickup';

-- Add constraint for pickup_status if not exists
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

-- Update total_meals_est based on quantity
UPDATE donations 
SET total_meals_est = ROUND(quantity_est_kg * 3)::INTEGER 
WHERE total_meals_est IS NULL;

-- =====================================================
-- 3. CREATE NOTIFICATIONS TABLE
-- =====================================================

CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL, -- 'donation_created', 'donation_in_transit', 'donation_received', 'thank_you_message'
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  data JSONB, -- Additional data (donation_id, image_url, etc.)
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  read_at TIMESTAMPTZ,
  
  -- Indexes
  CONSTRAINT notifications_type_check CHECK (
    type IN (
      'donation_created',
      'donation_pending_pickup', 
      'donation_picked_up',
      'donation_in_transit',
      'donation_delivered',
      'donation_received',
      'thank_you_message',
      'donation_cancelled'
    )
  )
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(user_id, is_read);

-- =====================================================
-- 4. CREATE FCM TOKENS TABLE (for push notifications)
-- =====================================================

CREATE TABLE IF NOT EXISTS fcm_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  token TEXT NOT NULL UNIQUE,
  device_id TEXT,
  platform TEXT, -- 'android', 'ios', 'web'
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  last_used_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_fcm_tokens_user_id ON fcm_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_fcm_tokens_token ON fcm_tokens(token);

-- =====================================================
-- 5. RLS POLICIES FOR NOTIFICATIONS
-- =====================================================

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Users can read their own notifications
DROP POLICY IF EXISTS "Users can view own notifications" ON notifications;
CREATE POLICY "Users can view own notifications"
ON notifications FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

-- Users can update their own notifications (mark as read)
DROP POLICY IF EXISTS "Users can update own notifications" ON notifications;
CREATE POLICY "Users can update own notifications"
ON notifications FOR UPDATE
TO authenticated
USING (auth.uid() = user_id);

-- System can insert notifications (we'll use service role for this)
DROP POLICY IF EXISTS "Service role can insert notifications" ON notifications;
CREATE POLICY "Service role can insert notifications"
ON notifications FOR INSERT
TO authenticated
WITH CHECK (true);

-- =====================================================
-- 6. RLS POLICIES FOR FCM TOKENS
-- =====================================================

ALTER TABLE fcm_tokens ENABLE ROW LEVEL SECURITY;

-- Users can manage their own FCM tokens
DROP POLICY IF EXISTS "Users can manage own fcm tokens" ON fcm_tokens;
CREATE POLICY "Users can manage own fcm tokens"
ON fcm_tokens FOR ALL
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- =====================================================
-- 7. FUNCTIONS
-- =====================================================

-- Function to create notification
CREATE OR REPLACE FUNCTION create_notification(
  p_user_id UUID,
  p_type TEXT,
  p_title TEXT,
  p_body TEXT,
  p_data JSONB DEFAULT '{}'::JSONB
)
RETURNS UUID AS $$
DECLARE
  v_notification_id UUID;
BEGIN
  INSERT INTO notifications (user_id, type, title, body, data)
  VALUES (p_user_id, p_type, p_title, p_body, p_data)
  RETURNING id INTO v_notification_id;
  
  RETURN v_notification_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to mark notification as read
CREATE OR REPLACE FUNCTION mark_notification_read(p_notification_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
  UPDATE notifications
  SET is_read = TRUE, read_at = NOW()
  WHERE id = p_notification_id AND user_id = auth.uid();
  
  RETURN FOUND;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get unread notification count
CREATE OR REPLACE FUNCTION get_unread_count()
RETURNS INTEGER AS $$
BEGIN
  RETURN (
    SELECT COUNT(*)::INTEGER
    FROM notifications
    WHERE user_id = auth.uid() AND is_read = FALSE
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get recipient statistics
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
    COALESCE(SUM(d.total_meals_est), 0)::INTEGER AS total_meals_received,
    COUNT(DISTINCT CASE WHEN d.pickup_status IN ('pending_pickup', 'picked_up') THEN d.id END)::INTEGER AS pending_donations,
    COUNT(DISTINCT CASE WHEN d.pickup_status = 'delivered' THEN d.id END)::INTEGER AS delivered_donations,
    COUNT(DISTINCT d.donor_id)::INTEGER AS total_donors
  FROM donations d
  WHERE d.destination_organization_id = p_organization_id
    AND d.status != 'cancelled';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- 8. TRIGGERS FOR AUTOMATIC NOTIFICATIONS
-- =====================================================

-- Function to send notification on donation status change
CREATE OR REPLACE FUNCTION notify_on_donation_status_change()
RETURNS TRIGGER AS $$
DECLARE
  v_donor_id UUID;
  v_org_user_id UUID;
  v_title TEXT;
  v_body TEXT;
BEGIN
  -- Get donor ID
  v_donor_id := NEW.donor_id;
  
  -- Get organization user (if exists)
  SELECT user_id INTO v_org_user_id
  FROM organizations
  WHERE id = NEW.destination_organization_id;
  
  -- Notify based on status change
  IF NEW.pickup_status = 'picked_up' AND (OLD.pickup_status IS NULL OR OLD.pickup_status = 'pending_pickup') THEN
    -- Notify donor: pickup confirmed
    PERFORM create_notification(
      v_donor_id,
      'donation_picked_up',
      'Donation Picked Up! 🚚',
      'Your donation "' || NEW.title || '" has been picked up and is on its way!',
      jsonb_build_object('donation_id', NEW.id, 'status', NEW.pickup_status)
    );
    
  ELSIF NEW.pickup_status = 'in_transit' AND OLD.pickup_status = 'picked_up' THEN
    -- Notify donor and recipient: in transit
    PERFORM create_notification(
      v_donor_id,
      'donation_in_transit',
      'Donation In Transit 🛣️',
      'Your donation "' || NEW.title || '" is now in transit to the destination.',
      jsonb_build_object('donation_id', NEW.id, 'status', NEW.pickup_status)
    );
    
    IF v_org_user_id IS NOT NULL THEN
      PERFORM create_notification(
        v_org_user_id,
        'donation_in_transit',
        'Incoming Donation! 📦',
        'A donation is on its way to your organization.',
        jsonb_build_object('donation_id', NEW.id, 'meals_est', NEW.total_meals_est)
      );
    END IF;
    
  ELSIF NEW.pickup_status = 'delivered' AND OLD.pickup_status = 'in_transit' THEN
    -- Notify recipient: delivered
    IF v_org_user_id IS NOT NULL THEN
      PERFORM create_notification(
        v_org_user_id,
        'donation_delivered',
        'Donation Delivered! 🎉',
        'A donation has arrived. Please confirm receipt and send a thank you message.',
        jsonb_build_object('donation_id', NEW.id, 'meals_est', NEW.total_meals_est)
      );
    END IF;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger
DROP TRIGGER IF EXISTS trigger_notify_donation_status ON donations;
CREATE TRIGGER trigger_notify_donation_status
AFTER UPDATE OF pickup_status ON donations
FOR EACH ROW
WHEN (NEW.pickup_status IS DISTINCT FROM OLD.pickup_status)
EXECUTE FUNCTION notify_on_donation_status_change();

-- Function to notify on thank you message
CREATE OR REPLACE FUNCTION notify_on_thank_you_message()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.received_message IS NOT NULL AND (OLD.received_message IS NULL OR OLD.received_message = '') THEN
    -- Notify donor: thank you message received
    PERFORM create_notification(
      NEW.donor_id,
      'thank_you_message',
      'Thank You Message Received! 💝',
      'The recipient has sent you a thank you message for your donation.',
      jsonb_build_object(
        'donation_id', NEW.id,
        'message', NEW.received_message,
        'photo_url', NEW.received_photo_url
      )
    );
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger
DROP TRIGGER IF EXISTS trigger_notify_thank_you ON donations;
CREATE TRIGGER trigger_notify_thank_you
AFTER UPDATE OF received_message ON donations
FOR EACH ROW
WHEN (NEW.received_message IS NOT NULL)
EXECUTE FUNCTION notify_on_thank_you_message();

-- =====================================================
-- 9. UPDATE ORGANIZATIONS TABLE
-- =====================================================

-- Add user_id to link organizations to auth users (for recipient login)
ALTER TABLE organizations ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id);
ALTER TABLE organizations ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- Create index
CREATE INDEX IF NOT EXISTS idx_organizations_user_id ON organizations(user_id);

-- =====================================================
-- COMPLETE! 
-- =====================================================
-- Next steps:
-- 1. Run this SQL in Supabase SQL Editor
-- 2. Create Flutter models and services
-- 3. Implement recipient home screen
-- 4. Implement notification system
-- 5. Setup Firebase Cloud Messaging
