import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  Future<void> _dial112() async {
    final uri = Uri(scheme: 'tel', path: '112');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 72),
              const SizedBox(height: 16),
              const Text(
                'No internet connection',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text('Please call reception or dial 112'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _dial112,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.emergencyRed),
                child: const Text('Call 112'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}