import 'package:flutter/material.dart';

import '../../models/alert_model.dart';
import '../../models/staff_model.dart';
import '../../services/cloud_function_service.dart';

class ResolveScreen extends StatefulWidget {
  const ResolveScreen({
    super.key,
    required this.alert,
    required this.staff,
  });

  final AlertModel alert;
  final StaffModel staff;

  @override
  State<ResolveScreen> createState() => _ResolveScreenState();
}

class _ResolveScreenState extends State<ResolveScreen> {
  final TextEditingController _notesController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    setState(() => _loading = true);
    try {
      await CloudFunctionService.instance.resolveAlert(
        alertId: widget.alert.alertId,
        staffUid: widget.staff.uid,
        resolutionNotes: _notesController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alert marked resolved.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Resolve failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final responseDuration = DateTime.now().difference(widget.alert.createdAt);
    final responseTime = '${responseDuration.inMinutes}m ${responseDuration.inSeconds % 60}s';

    return Scaffold(
      appBar: AppBar(title: const Text('Resolve Alert')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Response time: $responseTime'),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Resolution notes',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _resolve,
                child: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Mark Resolved'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
