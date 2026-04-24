import 'package:flutter/material.dart';

import 'staff_dashboard_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const StaffDashboardScreen(isAdminView: true);
  }
}
