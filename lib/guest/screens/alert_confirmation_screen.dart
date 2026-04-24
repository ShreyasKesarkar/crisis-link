import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../models/nearby_venue.dart';

class AlertConfirmationScreen extends StatelessWidget {
  const AlertConfirmationScreen({super.key, required this.venue, required this.alert});

  final NearbyVenue venue;
  final Map<String, dynamic> alert;

  @override
  Widget build(BuildContext context) {
    final room = alert['room']?.toString() ?? 'Unknown';
    final type = alert['type']?.toString() ?? 'Other';
    final phone = venue.phoneNumber.trim().isEmpty ? 'Not available' : venue.phoneNumber.trim();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) => Transform.scale(scale: value, child: child),
                  child: const Icon(Icons.check_circle, size: 92, color: AppColors.successGreen),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Help is on the way. Stay calm.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text('Room: $room'),
                Text('Type: $type'),
                const SizedBox(height: 8),
                const Text('Staff notified'),
                const SizedBox(height: 18),
                Text('Hotel phone number: $phone'),
                const SizedBox(height: 8),
                if (venue.phoneNumber.trim().isNotEmpty)
                  TextButton(
                    onPressed: () => launchUrl(
                      Uri(scheme: 'tel', path: venue.phoneNumber.trim()),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: const Text('Call Hotel Reception'),
                  ),
                const SizedBox(height: 8),
                const Text('Call 112 if immediate danger'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/',
                      (route) => false,
                    ),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.helpBlue),
                    child: const Text('Back to Start'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}