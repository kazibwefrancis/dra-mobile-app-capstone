# DRA-UG Food Donation App - Supabase Setup Guide

## Overview
This app now uses **Supabase** as the backend for authentication, database, and storage, with **local notifications** instead of Firebase Cloud Messaging.

## Prerequisites
- Flutter SDK 3.35.4 or later
- A Supabase account (free tier available at [supabase.com](https://supabase.com))
- Android Studio / Xcode for mobile development

## Supabase Setup Instructions

### 1. Create a Supabase Project

1. Go to [supabase.com](https://supabase.com) and sign up/login
2. Click "New Project"
3. Fill in:
   - **Project Name**: `dra-ug` (or your preferred name)
   - **Database Password**: Choose a strong password (save it!)
   - **Region**: Choose closest to your users (e.g., Central US, Europe)
4. Click "Create new project" and wait 2-3 minutes

### 2. Get Your API Credentials

1. Once your project is created, go to **Settings > API**
2. Copy these two values:
   - **Project URL** (looks like: `https://xxxxx.supabase.co`)
   - **anon/public key** (long string starting with `eyJ...`)

### 3. Configure the App

1. Open `lib/core/constants/supabase_constants.dart`
2. Replace the placeholder values:

```dart
static const String supabaseUrl = 'YOUR_SUPABASE_URL'; // Paste your Project URL
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY'; // Paste your anon key
```

### 4. Create Database Schema

1. In your Supabase dashboard, go to **SQL Editor**
2. Click "New query"
3. Copy the entire contents of `supabase_schema.sql` from the project root
4. Paste it into the SQL editor
5. Click "Run" (bottom right)
6. Wait for success message (should see "Success. No rows returned")

This will create:
- All necessary tables (users, donations, pickups, organizations, notifications)
- Row Level Security (RLS) policies for data protection
- PostGIS extension for location-based queries
- Helper functions for nearby donation searches

### 5. Create Storage Buckets

1. In Supabase dashboard, go to **Storage**
2. Create three buckets:

   **Bucket 1: donation-photos**
   - Click "New bucket"
   - Name: `donation-photos`
   - Public: ✅ Yes
   - Click "Create bucket"

   **Bucket 2: pickup-photos**
   - Name: `pickup-photos`
   - Public: ✅ Yes
   - Click "Create bucket"

   **Bucket 3: verification-docs**
   - Name: `verification-docs`
   - Public: ❌ No (only admins can access)
   - Click "Create bucket"

### 6. Configure Storage Policies

For each bucket, you need to set access policies:

**For `donation-photos` and `pickup-photos`:**
1. Click on the bucket
2. Go to "Policies" tab
3. Click "New policy" and add these:

   **Policy 1: Public Read Access**
   ```sql
   Target roles: public
   Policy name: Anyone can view photos
   Operation: SELECT
   Policy definition: true
   ```

   **Policy 2: Authenticated Upload**
   ```sql
   Target roles: authenticated
   Policy name: Authenticated users can upload
   Operation: INSERT
   Policy definition: auth.role() = 'authenticated'
   ```

**For `verification-docs`:**
1. Similar steps but restrict SELECT to admins:
   ```sql
   Policy definition: auth.uid() IN (SELECT id FROM public.users WHERE role = 'admin')
   ```

### 7. Enable Realtime (Optional but Recommended)

For live updates on donations and pickups:

1. Go to **Database > Replication**
2. Find and enable these tables:
   - ✅ `donations`
   - ✅ `pickups`
   - ✅ `notifications`

### 8. Install Dependencies

```bash
cd dra
flutter pub get
```

### 9. Run the App

**For Android:**
```bash
flutter run -d android
```

**For iOS:**
```bash
flutter run -d ios
```

**For Web:**
```bash
flutter run -d chrome
```

## Features Implemented

### Authentication
- ✅ Email/password signup with role selection
- ✅ Email/password login
- ✅ Password reset via email
- ✅ User profile management
- ✅ Role-based access control (donor, receiver, volunteer, admin)

### Donations
- ✅ Create donations with photos
- ✅ Browse nearby donations with OpenStreetMap
- ✅ Filter by distance and status
- ✅ Photo upload to Supabase Storage
- ✅ Image compression (<500KB)
- ✅ Offline support with SQLite queue

### Pickup Tracking
- ✅ Request donations
- ✅ Real-time driver location tracking
- ✅ Status timeline (Pending → Assigned → In Progress → Picked → Delivered)
- ✅ Photo proof for pickup and delivery
- ✅ OpenStreetMap route visualization

### Notifications
- ✅ Local notifications (no Firebase needed!)
- ✅ Donation created notifications
- ✅ Pickup status updates
- ✅ Organization verification alerts
- ✅ Works offline (queued and sent when online)

## Key Differences from Original Design

### Backend: REST API → Supabase
- **Before**: Custom REST API with Dio HTTP client
- **After**: Supabase client with real-time subscriptions
- **Benefits**: 
  - No backend server to maintain
  - Built-in authentication
  - Real-time updates out of the box
  - Automatic data validation with PostgreSQL
  - Free tier includes 500MB storage

### Notifications: Firebase → Local Notifications
- **Before**: Firebase Cloud Messaging
- **After**: Flutter Local Notifications
- **Benefits**:
  - No Firebase configuration needed
  - Works completely offline
  - No Google Services dependency
  - Simpler permission handling
  - Cross-platform (Android, iOS, Web)

### Storage: Custom API → Supabase Storage
- **Before**: Upload to /uploads endpoint, get back URLs
- **After**: Direct upload to Supabase Storage buckets
- **Benefits**:
  - CDN delivery for fast image loading
  - Automatic image optimization
  - Built-in access control
  - Public URLs for easy sharing

## Project Structure

```
lib/
├── core/
│   ├── constants/
│   │   ├── supabase_constants.dart     # Supabase URLs and keys
│   │   └── enums.dart                   # App enums
│   ├── services/
│   │   ├── supabase_auth_service.dart   # Authentication
│   │   ├── supabase_donation_service.dart # Donations CRUD
│   │   ├── supabase_pickup_service.dart  # Pickups CRUD
│   │   └── local_notification_service.dart # Notifications
│   ├── providers/                       # State management
│   └── models/                          # Data models
├── screens/
│   ├── donor/                           # Donor screens
│   ├── receiver/                        # Receiver screens
│   └── tracking/                        # Pickup tracking
└── auth/                                # Auth screens
```

## Testing the App

### Test User Roles

Create test accounts for each role:

1. **Individual Donor**
   - Can create donations
   - Can view their donation history
   - Can cancel donations

2. **Company Donor** (Restaurant/Farm)
   - Same as individual but requires organization name
   - Can create bulk donations

3. **Receiver** (Food Bank/Charity)
   - Can browse nearby donations
   - Can request donations
   - Needs to register organization

4. **Volunteer Driver**
   - Can see assigned pickups
   - Can update pickup status
   - Can send location updates

### Test Scenarios

1. **Create and Request Donation:**
   - Login as donor → Create donation with photos
   - Login as receiver → Browse donations → Request
   - Check that donation status updates

2. **Pickup Flow:**
   - Receiver requests donation
   - Driver sees pickup in their list
   - Driver updates status to "In Progress"
   - Driver uploads pickup photo
   - Driver updates to "Picked"
   - Driver uploads delivery photo
   - Status changes to "Delivered"

3. **Offline Support:**
   - Disconnect internet
   - Create a donation
   - Reconnect internet
   - Check that donation was created

## Troubleshooting

### "Invalid API credentials"
- Double-check `supabaseUrl` and `supabaseAnonKey` in `supabase_constants.dart`
- Make sure there are no extra spaces or quotes

### "Row Level Security policy violation"
- Run the schema SQL again to recreate policies
- Check that you're logged in before accessing protected data

### Photos not uploading
- Verify storage buckets exist
- Check bucket policies allow authenticated uploads
- Ensure bucket names match constants file

### Location not working
- Grant location permissions when prompted
- For iOS: Add keys to Info.plist
- For Android: Permissions auto-requested

### Notifications not showing
- Grant notification permissions when prompted
- For Android: Check notification channel settings
- For iOS: Permissions requested on first use

## Database Schema Overview

### Tables Created:
- **users**: Extended user profiles (links to Supabase auth.users)
- **organizations**: Food banks, charities, restaurants
- **donations**: Food donations with location data
- **pickups**: Pickup requests and tracking
- **notifications**: In-app notification history

### Key Features:
- **PostGIS**: Enabled for location queries (find nearby donations)
- **RLS**: Row-level security protects user data
- **Triggers**: Auto-create user profiles on signup
- **Functions**: `get_nearby_donations()` for radius searches

## Next Steps

### Optional Enhancements:
1. **Email Notifications**: Enable Supabase email templates
2. **Analytics**: Add Supabase analytics tracking
3. **Admin Dashboard**: Build web dashboard for verification
4. **Social Login**: Add Google/Apple sign-in via Supabase Auth
5. **Image Optimization**: Use Supabase image transformations

## Support

For issues:
1. Check Supabase logs: Dashboard > Logs
2. Check Flutter console for errors
3. Review RLS policies if access denied
4. Verify API keys are correct

## Resources

- [Supabase Docs](https://supabase.com/docs)
- [Flutter Supabase SDK](https://supabase.com/docs/reference/dart/introduction)
- [PostGIS Functions](https://postgis.net/docs/)
- [Flutter Local Notifications](https://pub.dev/packages/flutter_local_notifications)
