import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';

class OpeningScreen extends StatelessWidget {
  const OpeningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'CrisisLink',
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('Rapid emergency response for venues'),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/create-venue'),
                  child: const Text(AppStrings.createVenue),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pushNamed(context, '/join-venue'),
                  child: const Text(AppStrings.joinVenue),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                  child: const Text(AppStrings.login),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
