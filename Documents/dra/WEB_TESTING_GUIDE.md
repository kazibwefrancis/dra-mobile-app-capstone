# Web Testing Workaround Guide

## Problem
Firebase Messaging doesn't work on Flutter web with the current setup, causing compilation errors.

## Solution
We've temporarily disabled Firebase packages for web testing. You can easily switch between web and Android builds.

---

## For Web Testing (Current Setup)

### pubspec.yaml
```yaml
  # Push Notifications - TEMPORARILY DISABLED FOR WEB TESTING
  # Uncomment these for Android/iOS builds
  # firebase_core: ^2.24.2
  # firebase_messaging: ^14.7.10
```

### Run Commands
```bash
flutter clean
flutter pub get
flutter run -d chrome --web-port=8080
```

**What Works:**
- ✅ All UI screens (donor, recipient, notifications)
- ✅ Supabase auth, donations, notifications
- ✅ Browse donations, create donations
- ✅ Recipient dashboard and mark as received
- ✅ Notification list (from database)
- ✅ Image upload to Supabase storage

**What Doesn't Work:**
- ❌ Push notifications (FCM)
- ❌ Background notifications
- ❌ Token registration

---

## For Android/iOS Testing (Full Features)

### pubspec.yaml
Uncomment the Firebase lines:
```yaml
  # Push Notifications
  firebase_core: ^2.24.2
  firebase_messaging: ^14.7.10
```

### Run Commands
```bash
flutter clean
flutter pub get
flutter run  # Will auto-select Android device/emulator
```

**What Works:**
- ✅ Everything from web PLUS:
- ✅ Push notifications
- ✅ Background notifications
- ✅ FCM token registration
- ✅ Notification sounds and badges

---

## Quick Switch Script

### To Web Mode:
```powershell
# Edit pubspec.yaml and comment out Firebase lines
flutter clean ; flutter pub get ; flutter run -d chrome --web-port=8080
```

### To Android Mode:
```powershell
# Edit pubspec.yaml and uncomment Firebase lines
flutter clean ; flutter pub get ; flutter run
```

---

## Testing Checklist

### Web Testing Focus:
- [ ] User registration and login
- [ ] Donor: Create donation with photos
- [ ] Donor: View my donations
- [ ] Recipient: View dashboard with stats
- [ ] Recipient: Browse available donations
- [ ] Recipient: Mark donation as received (photo + message)
- [ ] View notifications list
- [ ] Notification badges and counts

### Android Testing Focus:
- [ ] All of the above PLUS:
- [ ] Receive push notification when donation status changes
- [ ] Receive push notification for thank you messages
- [ ] Notification sound/vibration
- [ ] Tap notification to open app
- [ ] Background notifications when app is closed

---

## Current Status
🌐 **Web Mode Active** - Firebase packages disabled for testing
