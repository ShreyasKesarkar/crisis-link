import 'package:flutter/material.dart';

import '../../models/staff_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      final credential = await AuthService.instance.signIn(
        email: _email.text.trim(),
        password: _password.text.trim(),
      );

      final uid = credential.user?.uid;
      if (uid == null) throw Exception('No user uid found.');
      final staff = await FirestoreService.instance.getStaff(uid);
      if (!mounted) return;
      _routeByRole(staff);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _routeByRole(StaffModel? staff) {
    if (staff == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Staff profile not found.')),
      );
      return;
    }

    if (!staff.isApproved) {
      Navigator.pushNamedAndRemoveUntil(context, '/waiting-approval', (_) => false);
      return;
    }

    if (staff.isAdmin) {
      Navigator.pushNamedAndRemoveUntil(context, '/admin-dashboard', (_) => false);
      return;
    }

    Navigator.pushNamedAndRemoveUntil(context, '/staff-dashboard', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _login,
              child: _loading
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }
}
