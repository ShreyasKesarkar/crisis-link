import 'package:cloud_functions/cloud_functions.dart';

class CloudFunctionService {
  CloudFunctionService._();

  static final CloudFunctionService instance = CloudFunctionService._();
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'asia-south1',
  );

  Future<void> joinVenue({
    required String venueCode,
    required String staffUid,
    required String name,
    required String email,
    required String role,
  }) async {
    final callable = _functions.httpsCallable('joinVenue');
    await callable.call({
      'venueCode': venueCode,
      'staffUid': staffUid,
      'name': name,
      'email': email,
      'role': role,
    });
  }

  Future<void> approveStaff({
    required String staffUid,
    required String adminUid,
  }) async {
    final callable = _functions.httpsCallable('approveStaff');
    await callable.call({'staffUid': staffUid, 'adminUid': adminUid});
  }

  Future<void> acknowledgeAlert({
    required String alertId,
    required String staffUid,
    required String staffName,
  }) async {
    final callable = _functions.httpsCallable('acknowledgeAlert');
    await callable.call({
      'alertId': alertId,
      'staffUid': staffUid,
      'staffName': staffName,
    });
  }

  Future<void> resolveAlert({
    required String alertId,
    required String staffUid,
    required String resolutionNotes,
  }) async {
    final callable = _functions.httpsCallable('resolveAlert');
    await callable.call({
      'alertId': alertId,
      'staffUid': staffUid,
      'resolutionNotes': resolutionNotes,
    });
  }

  Future<Map<String, dynamic>> createAlert({
    required String voiceText,
    required double lat,
    required double lng,
    required String venueId,
    String entryType = 'voice',
    String venueConfidence = 'gps',
    String channel = 'web',
  }) async {
    final callable = _functions.httpsCallable('createAlert');
    final result = await callable.call({
      'voiceText': voiceText,
      'lat': lat,
      'lng': lng,
      'venueId': venueId,
      'entryType': entryType,
      'venueConfidence': venueConfidence,
      'channel': channel,
    });
    return Map<String, dynamic>.from(result.data as Map);
  }
}
