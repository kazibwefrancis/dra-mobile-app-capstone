-- Storage Setup for DRA-UG
-- Run this in your Supabase SQL Editor

-- Create storage buckets
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
  ('donation-photos', 'donation-photos', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/jpg', 'image/webp']),
  ('pickup-photos', 'pickup-photos', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/jpg', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

-- Storage policies for donation-photos bucket
CREATE POLICY "Authenticated users can upload donation photos" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'donation-photos' AND 
    auth.role() = 'authenticated'
  );

CREATE POLICY "Anyone can view donation photos" ON storage.objects
  FOR SELECT USING (bucket_id = 'donation-photos');

CREATE POLICY "Users can update their own donation photos" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'donation-photos' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );

CREATE POLICY "Users can delete their own donation photos" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'donation-photos' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );

-- Storage policies for pickup-photos bucket
CREATE POLICY "Authenticated users can upload pickup photos" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'pickup-photos' AND 
    auth.role() = 'authenticated'
  );

CREATE POLICY "Anyone can view pickup photos" ON storage.objects
  FOR SELECT USING (bucket_id = 'pickup-photos');

CREATE POLICY "Users can update their own pickup photos" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'pickup-photos' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );

CREATE POLICY "Users can delete their own pickup photos" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'pickup-photos' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );
