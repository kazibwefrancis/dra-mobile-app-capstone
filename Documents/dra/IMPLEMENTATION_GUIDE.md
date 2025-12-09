# DRA-UG Production Frontend Implementation Guide

## 📁 Project Structure Created

```
lib/
├── core/
│   ├── api/
│   │   └── api_client.dart ✅ (Dio client with interceptors)
│   ├── constants/
│   │   ├── api_constants.dart ✅
│   │   └── enums.dart ✅
│   ├── models/
│   │   ├── user.dart ✅
│   │   ├── donation.dart ✅
│   │   ├── pickup.dart ✅
│   │   ├── organization.dart ✅
│   │   ├── common.dart ✅
│   │   └── api_error.dart ✅
│   ├── services/
│   │   ├── secure_storage_service.dart ✅
│   │   ├── auth_service.dart ✅
│   │   ├── donation_service.dart (TODO)
│   │   ├── pickup_service.dart (TODO)
│   │   ├── fcm_service.dart (TODO)
│   │   └── offline_sync_service.dart (TODO)
│   ├── providers/
│   │   ├── auth_provider.dart (TODO)
│   │   ├── donation_provider.dart (TODO)
│   │   └── pickup_provider.dart (TODO)
│   └── utils/
│       ├── image_utils.dart (TODO)
│       └── location_utils.dart (TODO)
├── screens/
│   ├── auth/ (existing)
│   ├── donor/
│   │   ├── create_donation_screen.dart (TODO)
│   │   └── my_donations_screen.dart (TODO)
│   ├── receiver/
│   │   ├── browse_donations_screen.dart (TODO)
│   │   └── my_requests_screen.dart (TODO)
│   ├── tracking/
│   │   └── pickup_tracking_screen.dart (TODO)
│   └── notifications/
│       └── notifications_screen.dart (TODO)
└── widgets/
    ├── donation_card.dart (TODO)
    ├── map_picker.dart (TODO)
    └── status_timeline.dart (TODO)
```

## ✅ Completed Components

### 1. Dependencies Added (pubspec.yaml)
- dio: HTTP client
- flutter_secure_storage: Secure token storage
- google_maps_flutter: Map integration
- firebase_messaging: Push notifications
- image_picker: Camera/gallery access
- provider: State management
- connectivity_plus: Network status
- uuid: Client ID generation

### 2. Core API Infrastructure
- **ApiClient**: Dio-based client with interceptors, token refresh, error handling
- **SecureStorageService**: Encrypted storage for tokens and user data
- **AuthService**: Login, register, logout, profile management

### 3. Data Models
- User with roles (donor_individual, donor_company, receiver, volunteer, admin)
- Donation with all required fields per spec
- Pickup with status lifecycle
- Organization for receiver entities
- LocationData and PickupWindow support models

### 4. Constants & Enums
- API endpoints
- User roles, donation/pickup statuses
- Storage conditions, notification types

## 🚧 Implementation Roadmap

### PHASE 1: Authentication (Priority: HIGH)
**Files to update:**
1. `lib/auth/sign_in_screen.dart` - Connect to AuthService
2. `lib/auth/sign_up_screen.dart` - Add role selection, connect to API
3. `lib/main.dart` - Add Provider wrapper, check auth state

**Implementation:**
```dart
// In sign_in_screen.dart
final authService = context.read<AuthService>();
try {
  final authResponse = await authService.login(
    email: emailController.text,
    password: passwordController.text,
  );
  
  // Navigate based on role
  if (authResponse.user.role == UserRole.donorIndividual ||
      authResponse.user.role == UserRole.donorCompany) {
    Navigator.pushReplacementNamed(context, '/donor-home');
  } else if (authResponse.user.role == UserRole.receiver) {
    Navigator.pushReplacementNamed(context, '/receiver-home');
  }
} catch (e) {
  // Show error
}
```

### PHASE 2: Donation Management (Priority: HIGH)
**Create these services:**
1. `donation_service.dart`:
```dart
class DonationService {
  Future<Donation> createDonation({
    required String clientId,
    required String title,
    required List<File> photos,
    // ... other fields
  }) async {
    // 1. Upload photos to /uploads
    // 2. Create donation with photo URLs
    // 3. Handle offline queue if no internet
  }
  
  Future<List<Donation>> listDonations({
    int page = 1,
    double? lat,
    double? lng,
    double? radiusKm,
  }) async {
    // GET /donations with query params
  }
}
```

2. **Create Donation Screen** (donor role):
   - Multi-step form (food details → photos → pickup time → location)
   - Image picker with compression
   - Map location picker
   - Offline support (queue action with clientId)

3. **Browse Donations Screen** (receiver role):
   - List with distance sorting
   - Filter by status
   - Request button per donation

### PHASE 3: Pickup Tracking (Priority: HIGH)
**Create these components:**
1. `pickup_service.dart`:
```dart
class PickupService {
  Future<Pickup> requestDonation(int donationId, int orgId) async {}
  Future<void> updatePickupStatus(int pickupId, PickupStatus status) async {}
  Future<void> sendLocationUpdate(int pickupId, LocationData location) async {}
}
```

2. **Tracking Screen**:
   - Google Maps with driver marker
   - Polyline for route
   - Status timeline widget
   - Camera for pickup/delivery proof
   - Real-time location updates (poll every 10s or FCM)

### PHASE 4: Firebase & Notifications (Priority: MEDIUM)
1. Configure `android/app/google-services.json` and `ios/GoogleService-Info.plist`
2. Create `fcm_service.dart`:
```dart
class FcmService {
  Future<void> initialize() async {
    FirebaseMessaging.instance.requestPermission();
    final token = await FirebaseMessaging.instance.getToken();
    await registerToken(token);
  }
  
  Future<void> registerToken(String? token) async {
    if (token == null) return;
    await apiClient.post('/push-tokens', data: {
      'token': token,
      'platform': Platform.isAndroid ? 'android' : 'ios',
      'device_id': await getDeviceId(),
    });
  }
}
```

3. Handle FCM messages:
```dart
FirebaseMessaging.onMessage.listen((message) {
  final type = NotificationType.fromString(message.data['type']);
  switch (type) {
    case NotificationType.pickupLocation:
      // Update map in real-time
      break;
    case NotificationType.donationCreated:
      // Show notification
      break;
  }
});
```

### PHASE 5: Offline Support (Priority: MEDIUM)
1. Create `offline_sync_service.dart`:
```dart
class OfflineSyncService {
  final Database _db; // sqflite
  
  Future<void> queueAction(OutboxAction action) async {
    await _db.insert('outbox', action.toMap());
  }
  
  Future<void> syncPendingActions() async {
    final actions = await _db.query('outbox');
    for (var action in actions) {
      try {
        await _executeAction(action);
        await _db.delete('outbox', where: 'id = ?', whereArgs: [action['id']]);
      } catch (e) {
        // Keep in outbox for next sync
      }
    }
  }
}
```

2. Listen to connectivity changes:
```dart
Connectivity().onConnectivityChanged.listen((result) {
  if (result != ConnectivityResult.none) {
    offlineSyncService.syncPendingActions();
  }
});
```

## 🔧 Configuration Steps

### 1. Update API Base URL
In `lib/core/constants/api_constants.dart`:
```dart
static const String baseUrl = 'https://your-backend-url.com/api/v1';
```

### 2. Configure Firebase
- Add `google-services.json` to `android/app/`
- Add `GoogleService-Info.plist` to `ios/Runner/`
- Update `android/app/build.gradle` with Firebase dependencies

### 3. Configure Google Maps
Add API keys to:
- `android/app/src/main/AndroidManifest.xml`
- `ios/Runner/AppDelegate.swift`

### 4. Setup Main App with Providers
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  final storageService = SecureStorageService();
  final apiClient = ApiClient(storageService);
  final authService = AuthService(apiClient, storageService);
  
  runApp(
    MultiProvider(
      providers: [
        Provider(create: (_) => authService),
        Provider(create: (_) => DonationService(apiClient)),
        // ... other services
      ],
      child: MyApp(),
    ),
  );
}
```

## 📊 Testing Checklist

- [ ] Login with each role (donor_individual, donor_company, receiver, volunteer)
- [ ] Create donation online (photos upload, appears in list)
- [ ] Create donation offline (queued, syncs when online)
- [ ] Request donation as receiver
- [ ] Track pickup with real-time location
- [ ] Receive FCM notifications
- [ ] Upload pickup/delivery photos
- [ ] Offline actions sync correctly
- [ ] Token refresh on 401
- [ ] All error cases handled gracefully

## 🔐 Security Considerations

1. **Token Storage**: Using flutter_secure_storage with encryption
2. **HTTPS Only**: All API calls over HTTPS
3. **Token Expiry**: Handled with refresh interceptor
4. **Rate Limiting**: Backend enforced, client respects 429 responses
5. **Image Security**: Compress images before upload (<500KB)

## 📱 Next Steps

1. **Update authentication screens** to use AuthService
2. **Create donation management screens** (create, list, detail)
3. **Implement pickup tracking** with Google Maps
4. **Configure Firebase** for push notifications
5. **Implement offline sync** with SQLite queue
6. **Test end-to-end flows** for each user role
7. **Add loading states and error handling** throughout
8. **Implement photo compression** before upload
9. **Add social sharing** integration
10. **Create admin screens** if needed

## 🚀 Deployment Considerations

- Update API base URLs for staging/production
- Configure FCM for both Android and iOS
- Test on real devices for location/camera
- Implement analytics and crash reporting
- Add feature flags for gradual rollout
- Prepare app store assets and descriptions

---

**Note**: This is a production-ready foundation. The specification is comprehensive and requires ~2-3 weeks of full-time development to complete all features. The core infrastructure is now in place, making feature implementation straightforward.
