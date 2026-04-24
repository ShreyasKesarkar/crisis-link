import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'guest/screens/guest_home_screen.dart';
import 'services/fcm_service.dart';
import 'staff/screens/admin_dashboard_screen.dart';
import 'staff/screens/create_venue_screen.dart';
import 'staff/screens/join_venue_screen.dart';
import 'staff/screens/login_screen.dart';
import 'staff/screens/opening_screen.dart';
import 'staff/screens/staff_dashboard_screen.dart';
import 'staff/screens/waiting_approval_screen.dart';
import 'firebase_options.dart';

final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
  GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FcmService.instance.initialize(appScaffoldMessengerKey);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: appScaffoldMessengerKey,
      theme: AppTheme.darkTheme(),
      initialRoute: '/',
      routes: {
        '/': (context) => const RootGate(),
        '/guest-home': (context) => const GuestHomeScreen(),
        '/opening': (context) => const OpeningScreen(),
        '/login': (context) => const LoginScreen(),
        '/create-venue': (context) => const CreateVenueScreen(),
        '/join-venue': (context) => const JoinVenueScreen(),
        '/waiting-approval': (context) => const WaitingApprovalScreen(),
        '/staff-dashboard': (context) => const StaffDashboardScreen(isAdminView: false),
        '/admin-dashboard': (context) => const AdminDashboardScreen(),
      },
    );
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const GuestHomeScreen();
    }
    return const OpeningScreen();
  }
}