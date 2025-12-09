import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/sign_up_screen.dart';
import 'auth/sign_in_screen.dart';
import 'auth/forgot_password_screen.dart';
import 'auth/enter_otp_screen.dart';
import 'auth/password_change_screen.dart';
import 'screens/home_screen.dart';
import 'screens/donor/create_donation_screen.dart';
import 'screens/donor/my_donations_screen.dart';
import 'screens/receiver/browse_donations_screen.dart';
import 'screens/tracking/pickup_tracking_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/recipient/recipient_home_screen.dart';
import 'screens/recipient/recipient_donations_list_screen.dart';
import 'screens/recipient/recipient_donation_detail_screen.dart';
import 'screens/recipient/mark_donation_received_screen.dart';
import 'core/services/supabase_auth_service.dart';
import 'core/services/supabase_donation_service.dart';
import 'core/services/supabase_pickup_service.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/fcm_service.dart'
    if (dart.library.html) 'core/services/fcm_service_stub.dart';
import 'core/services/notification_service.dart';
import 'core/services/network_service.dart';
import 'core/services/offline_sync_service.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/donation_provider.dart';
import 'core/providers/pickup_provider.dart';
import 'core/providers/notification_provider.dart';
import 'core/constants/enums.dart';
import 'core/constants/supabase_constants.dart';
import 'core/models/donation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: SupabaseConstants.supabaseUrl,
    anonKey: SupabaseConstants.supabaseAnonKey,
  );

  final supabase = Supabase.instance.client;

  // Initialize services
  final networkService = NetworkService();
  final offlineSyncService = OfflineSyncService();
  final notificationService = LocalNotificationService();
  final fcmService = FCMService();

  networkService.initialize();
  await offlineSyncService.initialize();

  // Skip local notifications setup on web to avoid plugin issues
  if (!kIsWeb) {
    await notificationService.initialize();
    await notificationService.requestPermissions();

    // Initialize Firebase Cloud Messaging
    try {
      await fcmService.initialize();
      print('FCM initialized successfully');
    } catch (e) {
      print('Failed to initialize FCM: $e');
    }
  }

  final authService = SupabaseAuthService(supabase);
  final donationService = SupabaseDonationService(supabase);
  final pickupService = SupabasePickupService(supabase);

  runApp(
    MultiProvider(
      providers: [
        Provider<SupabaseClient>.value(value: supabase),
        Provider<NetworkService>.value(value: networkService),
        Provider<OfflineSyncService>.value(value: offlineSyncService),
        Provider<LocalNotificationService>.value(value: notificationService),
        Provider<FCMService>.value(value: fcmService),
        Provider<SupabaseAuthService>.value(value: authService),
        Provider<SupabaseDonationService>.value(value: donationService),
        Provider<SupabasePickupService>.value(value: pickupService),
        ChangeNotifierProvider(create: (_) => AuthProvider(authService)),
        ChangeNotifierProvider(
          create: (_) => DonationProvider(donationService),
        ),
        ChangeNotifierProvider(create: (_) => PickupProvider(pickupService)),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DRA-UG',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        primaryColor: const Color(0xFF4DB8AC),
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4DB8AC),
          secondary: const Color(0xFFB4D766),
        ),
      ),
      home: const AuthWrapper(),
      routes: {
        '/sign-in': (context) => const SignInScreen(),
        '/sign-up': (context) => const SignUpScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/enter-otp': (context) => const EnterOtpScreen(),
        '/password-change': (context) => const PasswordChangeScreen(),
        '/home': (context) => const HomeScreen(),
        '/create-donation': (context) => const CreateDonationScreen(),
        '/my-donations': (context) => const MyDonationsScreen(),
        '/browse-donations': (context) => const BrowseDonationsScreen(),
        '/notifications': (context) => NotificationsScreen(),
        '/recipient-home': (context) => const RecipientHomeScreen(),
        '/recipient-donations': (context) {
          final args =
              ModalRoute.of(context)?.settings.arguments
                  as Map<String, dynamic>?;
          return RecipientDonationsListScreen(
            statusFilter: args?['filter'] as String?,
          );
        },
        '/profile': (context) => const ProfileScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/mark-donation-received') {
          final donation = settings.arguments as Donation;
          return MaterialPageRoute(
            builder: (context) =>
                MarkDonationReceivedScreen(donation: donation),
          );
        }
        if (settings.name == '/donation-details-recipient') {
          final donationId = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) =>
                RecipientDonationDetailScreen(donationId: donationId),
          );
        }
        return null;
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().checkAuthStatus();
      _initializeNotificationsIfAuthenticated();
    });
  }

  Future<void> _initializeNotificationsIfAuthenticated() async {
    final authProvider = context.read<AuthProvider>();

    // Wait for auth check
    await Future.delayed(const Duration(milliseconds: 500));

    if (authProvider.state == AppAuthState.authenticated &&
        authProvider.user != null) {
      final userId = authProvider.user!.id;

      // Initialize notification provider
      final notificationProvider = context.read<NotificationProvider>();
      await notificationProvider.initialize(userId);

      // Save FCM token if available
      if (!kIsWeb) {
        try {
          final fcmService = context.read<FCMService>();
          final fcmToken = fcmService.fcmToken;

          if (fcmToken != null) {
            try {
              await notificationProvider.saveFCMToken(
                token: fcmToken,
                deviceId: fcmService.getDeviceId(),
                platform: fcmService.getPlatform(),
              );
              print('FCM token saved to database');
            } catch (e) {
              print('Failed to save FCM token: $e');
            }
          }

          // Set up FCM callbacks
          fcmService.onMessageReceived = (message) {
            print('Foreground notification: ${message.notification?.title}');
            // Refresh notifications
            notificationProvider.refresh();
          };

          fcmService.onMessageOpened = (message) {
            print('Notification opened: ${message.notification?.title}');
            // Navigate to relevant screen if needed
          };

          fcmService.onTokenRefresh = (newToken) async {
            if (newToken != null) {
              try {
                await notificationProvider.saveFCMToken(
                  token: newToken,
                  deviceId: fcmService.getDeviceId(),
                  platform: fcmService.getPlatform(),
                );
                print('Refreshed FCM token saved');
              } catch (e) {
                print('Failed to save refreshed token: $e');
              }
            }
          };
        } catch (e) {
          print('FCM service not available: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        switch (authProvider.state) {
          case AppAuthState.initial:
          case AppAuthState.loading:
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF4DB8AC)),
              ),
            );

          case AppAuthState.authenticated:
            // Route based on user role
            final userRole = authProvider.user?.role;
            if (userRole == UserRole.receiver) {
              return const RecipientHomeScreen();
            }
            return const HomeScreen();

          case AppAuthState.unauthenticated:
          case AppAuthState.error:
            return const SignUpScreen();
        }
      },
    );
  }
}
