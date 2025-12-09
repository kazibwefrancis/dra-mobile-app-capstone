class SupabaseConstants {
  // TODO: Replace these with your actual Supabase project credentials
  // Get these from: https://supabase.com/dashboard/project/_/settings/api
  
  static const String supabaseUrl = 'https://omazxeievqvkzhotzchj.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9tYXp4ZWlldnF2a3pob3R6Y2hqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjUwODg2OTYsImV4cCI6MjA4MDY2NDY5Nn0.uvS4aosouQeMk1_P4NhI13U2HjfOcIScBZPUyEZrw9A';
  
  // Table names
  static const String usersTable = 'users';
  static const String donationsTable = 'donations';
  static const String pickupsTable = 'pickups';
  static const String organizationsTable = 'organizations';
  static const String notificationsTable = 'notifications';
  
  // Storage buckets
  static const String donationPhotosBucket = 'donation-photos';
  static const String pickupPhotosBucket = 'pickup-photos';
  static const String verificationDocsBucket = 'verification-docs';
}
