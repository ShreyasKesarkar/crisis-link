import 'package:cloud_firestore/cloud_firestore.dart';

class IncidentModel {
  final String id;
  final String venueId;
  final String room;
  final String floor;
  final String type;
  final int threatScore;
  final String threatLabel;
  final String suggestedAction;
  final String guestSpeech;
  final double lat;
  final double lng;
  final String status;
  final String? assignedTo;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String? responseTime;
  final String? resolutionNotes;

  const IncidentModel({
    required this.id,
    required this.venueId,
    required this.room,
    required this.floor,
    required this.type,
    required this.threatScore,
    required this.threatLabel,
    required this.suggestedAction,
    required this.guestSpeech,
    required this.lat,
    required this.lng,
    required this.status,
    this.assignedTo,
    required this.createdAt,
    this.resolvedAt,
    this.responseTime,
    this.resolutionNotes,
  });

  static double _toDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int _toInt(dynamic value, {int fallback = 1}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static DateTime _toDateTime(dynamic value, {DateTime? fallback}) {
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.now();
  }

  factory IncidentModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final map = doc.data() ?? <String, dynamic>{};
    final createdTs = map['createdAt'];
    final resolvedTs = map['resolvedAt'];

    return IncidentModel(
      id: doc.id,
      venueId: (map['venueId'] ?? '') as String,
      room: (map['room'] ?? '') as String,
      floor: (map['floor'] ?? '') as String,
      type: (map['type'] ?? 'Other') as String,
      threatScore: _toInt(map['threatScore']),
      threatLabel: (map['threatLabel'] ?? 'Minimal') as String,
      suggestedAction: (map['suggestedAction'] ?? '') as String,
      guestSpeech: (map['guestSpeech'] ?? '') as String,
      lat: _toDouble(map['lat']),
      lng: _toDouble(map['lng']),
      status: (map['status'] ?? 'active') as String,
      assignedTo: map['assignedTo'] as String?,
      createdAt: _toDateTime(createdTs),
      resolvedAt: resolvedTs == null ? null : _toDateTime(resolvedTs),
      responseTime: map['responseTime']?.toString(),
      resolutionNotes: map['resolutionNotes']?.toString(),
    );
  }
}
