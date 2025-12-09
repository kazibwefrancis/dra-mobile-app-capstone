# Firebase Cloud Messaging (FCM) Setup Guide

This guide walks you through setting up Firebase Cloud Messaging for push notifications in the DRA app.

## Prerequisites

- Flutter project already configured
- Access to Firebase Console (https://console.firebase.google.com)
- Google account

## Step 1: Create Firebase Project

1. Go to https://console.firebase.google.com
2. Click "Add project"
3. Enter project name: `dra-donation-app`
4. Enable/disable Google Analytics (optional)
5. Click "Create project"

## Step 2: Add Android App

### Register Android App

1. In Firebase Console, click "Add app" → Android icon
2. **Android package name**: `com.dra.app` (check `android/app/build.gradle.kts` for actual package)
3. **App nickname**: DRA Android (optional)
4. **Debug SHA-1**: Leave empty for now (needed for testing on physical devices)
5. Click "Register app"

### Download google-services.json

1. Download `google-services.json`
2. Move it to: `android/app/google-services.json`

### Configure Android Project

1. **Project-level build.gradle** (`android/build.gradle.kts`):
   ```kotlin
   buildscript {
       dependencies {
           classpath("com.google.gms:google-services:4.4.0")
       }
   }
   ```

2. **App-level build.gradle** (`android/app/build.gradle.kts`):
   ```kotlin
   plugins {
       id("com.android.application")
       id("com.google.gms.google-services")  // Add this line
   }

   dependencies {
       implementation(platform("com.google.firebase:firebase-bom:32.7.0"))
       implementation("com.google.firebase:firebase-messaging")
   }
   ```

3. **AndroidManifest.xml** (`android/app/src/main/AndroidManifest.xml`):
   ```xml
   <manifest>
       <uses-permission android:name="android.permission.INTERNET"/>
       <uses-permission android:name="android.permission.VIBRATE"/>
       <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
       
       <application>
           <!-- FCM Service -->
           <service
               android:name="com.google.firebase.messaging.FirebaseMessagingService"
               android:exported="false">
               <intent-filter>
                   <action android:name="com.google.firebase.MESSAGING_EVENT"/>
               </intent-filter>
           </service>

           <!-- Notification icon -->
           <meta-data
               android:name="com.google.firebase.messaging.default_notification_icon"
               android:resource="@mipmap/ic_launcher" />
           
           <!-- Notification color -->
           <meta-data
               android:name="com.google.firebase.messaging.default_notification_color"
               android:resource="@color/notification_color" />

           <!-- Notification channel -->
           <meta-data
               android:name="com.google.firebase.messaging.default_notification_channel_id"
               android:value="dra_donation_channel" />
       </application>
   </manifest>
   ```

## Step 3: Add iOS App

### Register iOS App

1. In Firebase Console, click "Add app" → iOS icon
2. **iOS bundle ID**: `com.dra.app` (check `ios/Runner.xcodeproj` for actual bundle ID)
3. **App nickname**: DRA iOS (optional)
4. Download `GoogleService-Info.plist`
5. Open Xcode: `open ios/Runner.xcworkspace`
6. Drag `GoogleService-Info.plist` into `Runner/Runner` folder in Xcode
7. Check "Copy items if needed"

### Configure iOS Project

1. **Enable Push Notifications** in Xcode:
   - Select `Runner` → `Signing & Capabilities`
   - Click `+ Capability`
   - Add "Push Notifications"
   - Add "Background Modes" → Check "Remote notifications"

2. **Upload APNs Certificate** (Apple Push Notification service):
   - Go to Apple Developer Portal: https://developer.apple.com
   - Go to "Certificates, Identifiers & Profiles"
   - Create APNs certificate
   - Download and upload to Firebase Console → Project Settings → Cloud Messaging → iOS app → APNs certificate

## Step 4: Flutter Configuration

### Install Dependencies

```bash
flutter pub get
```

Dependencies already added to `pubspec.yaml`:
- `firebase_core: ^2.24.2`
- `firebase_messaging: ^14.7.10`
- `flutter_local_notifications: ^17.0.0`

### Initialize FCM in App

Update `lib/main.dart`:

```dart
import 'package:firebase_core/firebase_core.dart';
import 'core/services/fcm_service.dart';
import 'core/providers/notification_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Initialize FCM
  final fcmService = FCMService();
  await fcmService.initialize();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        // ... other providers
      ],
      child: MyApp(),
    ),
  );
}
```

### Register FCM Token on Login

In `AuthProvider` or after successful login:

```dart
Future<void> _registerFCMToken() async {
  final fcmService = FCMService();
  final notificationService = NotificationService();
  
  final token = fcmService.fcmToken;
  if (token != null && _user != null) {
    await notificationService.saveFCMToken(
      userId: _user!.id,
      token: token,
      deviceId: fcmService.getDeviceId(),
      platform: fcmService.getPlatform(),
    );
  }
}
```

### Set Up Notification Handlers

```dart
void _setupFCMHandlers() {
  final fcmService = FCMService();
  
  // Foreground message
  fcmService.onMessageReceived = (message) {
    print('Message received: ${message.notification?.title}');
    // Refresh notifications
    context.read<NotificationProvider>().refresh();
  };
  
  // Message opened (background/terminated)
  fcmService.onMessageOpened = (message) {
    print('Message opened: ${message.data}');
    // Navigate to donation details
    if (message.data.containsKey('donation_id')) {
      Navigator.pushNamed(context, '/donation-details', 
        arguments: message.data['donation_id']);
    }
  };
  
  // Token refresh
  fcmService.onTokenRefresh = (newToken) {
    // Update token in database
    _registerFCMToken();
  };
}
```

## Step 5: Supabase Database Setup

Run the SQL setup script:

```sql
-- Already created in supabase_notifications_setup.sql
-- This includes:
-- 1. fcm_tokens table
-- 2. notifications table
-- 3. Functions: create_notification, mark_notification_read
-- 4. Triggers: notify_on_donation_status_change, notify_on_thank_you_message
```

Go to Supabase Dashboard → SQL Editor → Run `supabase_notifications_setup.sql`

## Step 6: Supabase Edge Function for Push Notifications

Create Supabase Edge Function to send FCM push notifications:

```typescript
// supabase/functions/send-push-notification/index.ts
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const FCM_SERVER_KEY = Deno.env.get('FCM_SERVER_KEY')!

serve(async (req) => {
  const { userId, title, body, data } = await req.json()
  
  // Get user's FCM tokens from database
  const { data: tokens, error } = await supabaseClient
    .from('fcm_tokens')
    .select('token')
    .eq('user_id', userId)
    .eq('is_active', true)
  
  if (error || !tokens || tokens.length === 0) {
    return new Response(JSON.stringify({ error: 'No tokens found' }), {
      status: 400,
      headers: { 'Content-Type': 'application/json' }
    })
  }
  
  // Send FCM notification to each token
  const results = await Promise.all(
    tokens.map(({ token }) =>
      fetch('https://fcm.googleapis.com/fcm/send', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `key=${FCM_SERVER_KEY}`
        },
        body: JSON.stringify({
          to: token,
          notification: { title, body },
          data: data || {}
        })
      })
    )
  )
  
  return new Response(JSON.stringify({ success: true }), {
    headers: { 'Content-Type': 'application/json' }
  })
})
```

## Step 7: Testing

### Test FCM Setup

1. **Check FCM Token**:
   - Run the app
   - Check console for "FCM Token: ..."
   - Copy the token

2. **Send Test Notification from Firebase Console**:
   - Go to Firebase Console → Cloud Messaging
   - Click "Send your first message"
   - Enter title and body
   - Click "Send test message"
   - Paste FCM token
   - Click "Test"

3. **Test with Supabase Trigger**:
   - Create a donation
   - Update pickup_status to trigger notification
   - Check if notification appears

### Test Scenarios

1. **App in foreground**: Notification shown via local notification
2. **App in background**: Notification in system tray, tapping opens app
3. **App terminated**: Notification in system tray, tapping opens app

## Step 8: Production Considerations

### Security

1. **Secure FCM Server Key**: Store in Supabase Vault, not in code
2. **Validate tokens**: Remove invalid/expired tokens from database
3. **Rate limiting**: Prevent notification spam

### Performance

1. **Batch notifications**: Group notifications for same user
2. **Clean up old tokens**: Remove tokens from logged-out devices
3. **Monitor usage**: Track notification delivery rates

### User Experience

1. **Notification settings**: Allow users to enable/disable notification types
2. **Quiet hours**: Don't send notifications at night (implement in Edge Function)
3. **Localization**: Support multiple languages in notifications

## Troubleshooting

### Android Issues

**Problem**: No notifications received
- Check `google-services.json` is in `android/app/`
- Verify package name matches Firebase Console
- Check logcat: `adb logcat | grep FCM`

**Problem**: Notifications only work when app is open
- Add `FirebaseMessagingService` to `AndroidManifest.xml`
- Check background message handler is top-level function

### iOS Issues

**Problem**: No notifications on iOS
- Upload APNs certificate to Firebase Console
- Enable "Push Notifications" capability in Xcode
- Check iOS device is registered in Apple Developer Portal

**Problem**: Permission denied
- Request notification permission in app
- Check iOS Settings → App → Notifications

### Common Issues

**Problem**: Token is null
- Ensure Firebase is initialized before FCM
- Check internet connection
- Restart app

**Problem**: Notifications not showing in foreground
- Local notifications plugin must be initialized
- Check notification channel for Android

## Next Steps

1. ✅ Firebase project created
2. ✅ Android app configured
3. ✅ iOS app configured
4. ✅ FCM service implemented
5. ✅ Database triggers set up
6. ⏳ Supabase Edge Function for push notifications
7. ⏳ Test on physical devices
8. ⏳ Deploy to production

## Resources

- [Firebase Console](https://console.firebase.google.com)
- [FlutterFire Documentation](https://firebase.flutter.dev)
- [FCM Documentation](https://firebase.google.com/docs/cloud-messaging)
- [Supabase Edge Functions](https://supabase.com/docs/guides/functions)
