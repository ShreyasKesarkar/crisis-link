import 'package:firebase_database/firebase_database.dart';

import '../models/alert_model.dart';

class RealtimeDbService {
  RealtimeDbService._();

  static final RealtimeDbService instance = RealtimeDbService._();
  final DatabaseReference _alertsRef = FirebaseDatabase.instance.ref('alerts');
  final DatabaseReference _staffRef = FirebaseDatabase.instance.ref('staff');

  Stream<List<AlertModel>> watchVenueAlerts(String venueId) {
    return _alertsRef
        .orderByChild('venueId')
        .equalTo(venueId)
        .onValue
        .map((event) {
      final value = event.snapshot.value;
      if (value == null || value is! Map) return <AlertModel>[];

      final alerts = value.entries
          .map(
            (entry) => AlertModel.fromMap(
              entry.key as String,
              entry.value as Map<dynamic, dynamic>,
            ),
          )
          .toList();

      alerts.sort((a, b) => b.threatScore.compareTo(a.threatScore));
      return alerts;
    });
  }

  Future<void> syncStaffPresence({
    required String uid,
    required String name,
    required String venueId,
    required String role,
    required bool isOnDuty,
    required bool isApproved,
    String? fcmToken,
  }) {
    return _staffRef.child(uid).update({
      'name': name,
      'venueId': venueId,
      'role': role,
      'isOnDuty': isOnDuty,
      'isApproved': isApproved,
      'fcmToken': fcmToken ?? '',
    });
  }

  Future<void> updateStaffDuty({
    required String uid,
    required bool isOnDuty,
  }) {
    return _staffRef.child(uid).update({'isOnDuty': isOnDuty});
  }

  Future<void> updateStaffToken({
    required String uid,
    required String token,
  }) {
    return _staffRef.child(uid).update({'fcmToken': token});
  }

  Future<void> removeStaff(String uid) {
    return _staffRef.child(uid).remove();
  }
}
