import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/cloud_function_service.dart';
import '../../services/firestore_service.dart';

class JoinVenueScreen extends StatefulWidget {
  const JoinVenueScreen({super.key});

  @override
  State<JoinVenueScreen> createState() => _JoinVenueScreenState();
}

class _JoinVenueScreenState extends State<JoinVenueScreen> {
  final _name = TextEditingController();
  final _venueCode = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _role = 'security';
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _venueCode.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() => _loading = true);
    try {
      final name = _name.text.trim();
      final email = _email.text.trim();
      final password = _password.text.trim();
      final venueCode = _venueCode.text.trim().toUpperCase();

      if (name.isEmpty || email.isEmpty || password.isEmpty || venueCode.isEmpty) {
        throw Exception('All fields are required.');
      }

      final venue = await FirestoreService.instance.getVenueByCode(venueCode);
      if (venue == null) {
        throw Exception('Invalid venue code.');
      }

      final auth = await AuthService.instance.register(
        email: email,
        password: password,
      );
      final uid = auth.user?.uid;
      if (uid == null) throw Exception('No uid found.');

      // Ensure fresh auth token is available for callable auth checks.
      await auth.user?.getIdToken(true);

      // Call Cloud Function to join venue
      await CloudFunctionService.instance.joinVenue(
        venueCode: venueCode,
        staffUid: uid,
        name: name,
        email: email,
        role: _role,
      );

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/waiting-approval', (_) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to join venue: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Venue')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 12),
            TextField(controller: _venueCode, decoration: const InputDecoration(labelText: 'Venue Code')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'security', child: Text('Security')),
                DropdownMenuItem(value: 'medical', child: Text('Medical')),
                DropdownMenuItem(value: 'manager', child: Text('Manager')),
              ],
              onChanged: (value) => setState(() => _role = value ?? 'security'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _join,
              child: _loading
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : const Text('Request Join'),
            ),
          ],
        ),
      ),
    );
  }
}
