import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/nearby_venue.dart';
import '../../services/cloud_function_service.dart';
import 'alert_confirmation_screen.dart';

class TextHelpScreen extends StatefulWidget {
  const TextHelpScreen({super.key, required this.venue, required this.position});

  final NearbyVenue venue;
  final Position position;

  @override
  State<TextHelpScreen> createState() => _TextHelpScreenState();
}

class _TextHelpScreenState extends State<TextHelpScreen> {
  final _controller = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() => _loading = true);
    try {
      final result = await CloudFunctionService.instance.createAlert(
        voiceText: text,
        lat: widget.position.latitude,
        lng: widget.position.longitude,
        venueId: widget.venue.venueId,
        entryType: 'text',
        venueConfidence: 'gps',
        channel: 'web',
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AlertConfirmationScreen(
            venue: widget.venue,
            alert: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send help request: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Need Help')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Type what you need',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _send,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.helpBlue),
                child: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}