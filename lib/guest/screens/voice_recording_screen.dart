import 'dart:math' as math;
import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/constants/app_colors.dart';
import '../../models/nearby_venue.dart';
import '../../services/cloud_function_service.dart';
import 'alert_confirmation_screen.dart';

class VoiceRecordingScreen extends StatefulWidget {
  const VoiceRecordingScreen({
    super.key,
    required this.venue,
    required this.position,
    required this.entryType,
    required this.channel,
  });

  final NearbyVenue venue;
  final Position position;
  final String entryType;
  final String channel;

  @override
  State<VoiceRecordingScreen> createState() => _VoiceRecordingScreenState();
}

class _VoiceRecordingScreenState extends State<VoiceRecordingScreen>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speechToText = SpeechToText();
  late final AnimationController _waveController;
  Timer? _silenceTimer;
  bool _ready = false;
  bool _listening = false;
  bool _processing = false;
  bool _submitted = false;
  String? _localeId;
  String _spokenText = '';
  String _lastNonEmptySpokenText = '';
  String _statusText = 'Preparing microphone...';

  bool _isMeaningfulTranscript(String text) {
    final normalized = text.trim();
    if (normalized.length >= 12) return true;
    final words = normalized.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    return words >= 3;
  }

  String _normalizeTranscript(String input) {
    final text = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return text;

    // Remove consecutive duplicate words: "help help help" -> "help"
    final words = text.split(' ');
    final dedupedWords = <String>[];
    for (final word in words) {
      if (dedupedWords.isEmpty || dedupedWords.last.toLowerCase() != word.toLowerCase()) {
        dedupedWords.add(word);
      }
    }

    // Remove immediate duplicate short phrases: "need help need help" -> "need help"
    var result = dedupedWords.join(' ');
    final phraseRepeat = RegExp(r'\b(.{1,60}?)\s+\1\b', caseSensitive: false);
    var previous = '';
    while (result != previous) {
      previous = result;
      result = result.replaceAllMapped(phraseRepeat, (m) => m.group(1) ?? '');
      result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _statusText = 'Tap Start and speak clearly.';
  }

  Future<void> _initializeSpeech() async {
    try {
      final available = await _speechToText.initialize(
        onStatus: _onStatus,
        onError: _onSpeechError,
        debugLogging: true,
      );

      if (available) {
        final locales = await _speechToText.locales();
        final preferred = locales.where((l) => l.localeId.toLowerCase() == 'en_in');
        if (preferred.isNotEmpty) {
          _localeId = preferred.first.localeId;
        } else {
          final fallback = locales.where((l) => l.localeId.toLowerCase() == 'en_us');
          _localeId = fallback.isNotEmpty ? fallback.first.localeId : null;
        }
      }

      if (!mounted) return;
      setState(() {
        _ready = available;
        _statusText = available
            ? 'Microphone ready${_localeId != null ? ' (${_localeId!})' : ''}. Tap Start.'
            : 'Microphone unavailable';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ready = false;
        _statusText = 'Microphone unavailable';
      });
    }
  }

  void _onStatus(String status) {
    if (!mounted) return;
    if (status.toLowerCase().contains('listening')) {
      setState(() => _statusText = 'Listening... Tell us what happened');
    } else if (status.toLowerCase().contains('done')) {
      if (_submitted || _processing) return;

      if (_isMeaningfulTranscript(_spokenText)) {
        _finishListening();
      } else {
        setState(() {
          _listening = false;
          _statusText = 'Speech too short. Please say the full issue, then tap Stop.';
        });
      }
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() {
      _listening = false;
      _statusText = 'Mic error: ${error.errorMsg}. Tap Start to retry.';
    });
  }

  Future<void> _startListening() async {
    if (_processing) return;

    if (!_ready) {
      await _initializeSpeech();
      if (!_ready) return;
    }

    _silenceTimer?.cancel();
    await _speechToText.stop();

    setState(() {
      _listening = true;
      _spokenText = '';
      _submitted = false;
      _statusText = 'Listening... Tell us what happened';
    });

    try {
      await _speechToText.listen(
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 8),
        onResult: _onSpeechResult,
        localeId: _localeId,
        listenOptions: SpeechListenOptions(
          partialResults: false,
          listenMode: ListenMode.confirmation,
          cancelOnError: true,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _statusText = 'Unable to start microphone: $e';
      });
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: 5), () {
      if (_isMeaningfulTranscript(_spokenText) || _isMeaningfulTranscript(_lastNonEmptySpokenText)) {
        _finishListening();
      } else {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _statusText = 'Speech too short. Please continue and tap Stop when done.';
        });
      }
    });
    final recognized = _normalizeTranscript(result.recognizedWords);
    setState(() {
      _spokenText = recognized;
    });
    if (recognized.isNotEmpty) {
      _lastNonEmptySpokenText = recognized;
    }
  }

  Future<void> _finishListening() async {
    if (_processing || _submitted) return;
    _silenceTimer?.cancel();
    await _speechToText.stop();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    var finalText = _spokenText.trim();
    if (finalText.isEmpty) {
      finalText = _lastNonEmptySpokenText.trim();
    }

    setState(() {
      _listening = false;
      _processing = true;
      _submitted = true;
      _statusText = 'Processing alert...';
    });

    try {
      final textToSend = finalText.isEmpty ? 'Emergency assistance needed.' : finalText;

      final result = await CloudFunctionService.instance.createAlert(
        voiceText: textToSend,
        lat: widget.position.latitude,
        lng: widget.position.longitude,
        venueId: widget.venue.venueId,
        entryType: widget.entryType,
        venueConfidence: 'gps',
        channel: widget.channel,
      );

      if (!mounted) return;
      if (finalText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No clear speech detected. Sent generic emergency alert.'),
          ),
        );
      }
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
      setState(() {
        _processing = false;
        _submitted = false;
        _statusText = 'Failed to send alert. Please try again.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send alert: $e')),
      );
    }
  }

  void _cancel() {
    _silenceTimer?.cancel();
    _speechToText.stop();
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _waveController.dispose();
    _speechToText.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 12),
              const Icon(Icons.mic, size: 72, color: AppColors.emergencyRed),
              const SizedBox(height: 12),
              const Text(
                'Listening... Tell us what happened',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              _SoundWave(controller: _waveController, active: _listening),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _spokenText.isEmpty ? _statusText : _spokenText,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _processing ? null : _cancel,
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _processing
                          ? null
                          : (_listening ? _finishListening : _startListening),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.helpBlue),
                      child: _processing
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_listening ? 'Stop' : 'Start'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoundWave extends StatelessWidget {
  const _SoundWave({required this.controller, required this.active});

  final AnimationController controller;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final progress = active ? controller.value : 0.25;
        return SizedBox(
          height: 54,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(7, (index) {
              final base = 12.0 + (index % 3) * 6.0;
              final wave = active
                  ? (8 + 18 * (0.5 + 0.5 * math.sin((progress * math.pi * 2) + index * 0.7)))
                  : base;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  width: 7,
                  height: wave,
                  decoration: BoxDecoration(
                    color: AppColors.helpBlue,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}