import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/incident_model.dart';
import '../models/staff_model.dart';
import '../models/venue_model.dart';

class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static double _toDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int _toInt(dynamic value, {int fallback = 200}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  Future<StaffModel?> getStaff(String uid) async {
    final doc = await _firestore.collection('staff').doc(uid).get();
    if (!doc.exists) return null;
    return StaffModel.fromMap(doc.data()!);
  }

  Future<String> createVenue(VenueModel venue) async {
    final ref = await _firestore.collection('venues').add(venue.toMap());
    return ref.id;
  }

  Future<void> createStaff(StaffModel staff) {
    return _firestore.collection('staff').doc(staff.uid).set(staff.toMap());
  }

  Future<VenueModel?> getVenueByCode(String venueCode) async {
    final query = await _firestore
        .collection('venues')
        .where('venueCode', isEqualTo: venueCode.trim().toUpperCase())
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    final doc = query.docs.first;
    return VenueModel.fromMap(doc.id, doc.data());
  }

  Future<List<VenueModel>> getAllVenues() async {
    final snapshot = await _firestore.collection('venues').get();
    return snapshot.docs.map((doc) => VenueModel.fromMap(doc.id, doc.data())).toList();
  }

  Future<int> normalizeVenueNumericFields() async {
    final snapshot = await _firestore.collection('venues').get();
    var updatedCount = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final lat = _toDouble(data['lat']);
      final lng = _toDouble(data['lng']);
      final radiusMeters = _toInt(data['radiusMeters']);

      final shouldUpdate =
          data['lat'] != lat || data['lng'] != lng || data['radiusMeters'] != radiusMeters;

      if (!shouldUpdate) continue;

      await doc.reference.update({
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      updatedCount += 1;
    }

    return updatedCount;
  }

  Future<void> addPendingStaff({
    required String venueId,
    required String staffUid,
  }) {
    return _firestore.collection('venues').doc(venueId).update({
      'pendingStaff': FieldValue.arrayUnion([staffUid]),
    });
  }

  Stream<List<IncidentModel>> watchIncidents({
    required String venueId,
    String? status,
  }) {
    final normalizedStatus = status?.trim().toLowerCase();

    return _firestore
        .collection('incidents')
        .where('venueId', isEqualTo: venueId)
        .snapshots()
        .map((snapshot) {
          final incidents = snapshot.docs
              .map((doc) => IncidentModel.fromFirestore(doc))
              .where((incident) {
                if (normalizedStatus == null) return true;
                return incident.status.trim().toLowerCase() == normalizedStatus;
              })
              .toList();

          incidents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return incidents;
        });
  }

  Stream<List<StaffModel>> watchStaff({
    required String venueId,
    required bool approved,
  }) {
    return _firestore
        .collection('staff')
        .where('venueId', isEqualTo: venueId)
        .where('isApproved', isEqualTo: approved)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => StaffModel.fromMap(doc.data()))
            .toList());
  }

  Future<void> updateStaffDutyStatus({
    required String uid,
    required bool isOnDuty,
  }) {
    return _firestore.collection('staff').doc(uid).update({
      'isOnDuty': isOnDuty,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStaffRole({
    required String uid,
    required String role,
  }) {
    return _firestore.collection('staff').doc(uid).update({
      'role': role,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStaffFcmToken({
    required String uid,
    required String token,
  }) {
    return _firestore.collection('staff').doc(uid).update({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> rejectPendingStaff({
    required String venueId,
    required String staffUid,
  }) async {
    await _firestore.collection('venues').doc(venueId).update({
      'pendingStaff': FieldValue.arrayRemove([staffUid]),
    });

    await _firestore.collection('staff').doc(staffUid).update({
      'isApproved': false,
      'venueId': venueId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeStaffFromVenue({
    required String venueId,
    required String staffUid,
  }) async {
    await _firestore.collection('venues').doc(venueId).update({
      'approvedStaff': FieldValue.arrayRemove([staffUid]),
      'pendingStaff': FieldValue.arrayRemove([staffUid]),
    });

    await _firestore.collection('staff').doc(staffUid).delete();
  }

  Future<VenueModel?> getVenueById(String venueId) async {
    final doc = await _firestore.collection('venues').doc(venueId).get();
    if (!doc.exists) return null;
    return VenueModel.fromMap(doc.id, doc.data()!);
  }

  Stream<VenueModel?> watchVenue(String venueId) {
    return _firestore.collection('venues').doc(venueId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return VenueModel.fromMap(doc.id, doc.data()!);
    });
  }

  Future<void> updateVenue({
    required String venueId,
    required String name,
    required String address,
    required String type,
    required String phoneNumber,
    double? lat,
    double? lng,
  }) {
    final data = {
      'name': name,
      'address': address,
      'type': type,
      'phoneNumber': phoneNumber,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (lat != null) data['lat'] = lat;
    if (lng != null) data['lng'] = lng;

    return _firestore.collection('venues').doc(venueId).update(data);
  }

  Future<Map<String, dynamic>> getMonthlyAnalytics({
    required String venueId,
  }) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);

    final snapshot = await _firestore
        .collection('incidents')
        .where('venueId', isEqualTo: venueId)
        .where('createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .get();

    final docs = snapshot.docs;
    if (docs.isEmpty) {
      return {
        'totalIncidents': 0,
        'averageResponseTimeMinutes': 0,
        'mostCommonType': 'N/A',
      };
    }

    final typeCount = <String, int>{};
    var responseMinutesTotal = 0.0;
    var responseCount = 0;

    for (final doc in docs) {
      final data = doc.data();
      final type = (data['type'] ?? 'Other') as String;
      typeCount[type] = (typeCount[type] ?? 0) + 1;

      final responseTime = (data['responseTime'] ?? '') as String;
      final match = RegExp(r'^(\d+)m').firstMatch(responseTime);
      if (match != null) {
        responseMinutesTotal += double.tryParse(match.group(1) ?? '0') ?? 0;
        responseCount += 1;
      }
    }

    String mostCommonType = 'N/A';
    var most = -1;
    typeCount.forEach((key, value) {
      if (value > most) {
        most = value;
        mostCommonType = key;
      }
    });

    return {
      'totalIncidents': docs.length,
      'averageResponseTimeMinutes': responseCount == 0
          ? 0
          : (responseMinutesTotal / responseCount).round(),
      'mostCommonType': mostCommonType,
    };
  }
}
