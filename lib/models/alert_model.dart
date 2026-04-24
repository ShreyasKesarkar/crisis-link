class AlertModel {
  final String alertId;
  final String firestoreId;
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

  const AlertModel({
    required this.alertId,
    required this.firestoreId,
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

  static DateTime _toDateTime(dynamic value) {
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    if (value is String) {
      final fromIso = DateTime.tryParse(value);
      if (fromIso != null) return fromIso;
      final fromMs = int.tryParse(value);
      if (fromMs != null) return DateTime.fromMillisecondsSinceEpoch(fromMs);
    }
    return DateTime.now();
  }

  factory AlertModel.fromMap(String alertId, Map<dynamic, dynamic> map) {
    return AlertModel(
      alertId: alertId,
      firestoreId: (map['firestoreId'] ?? '') as String,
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
      createdAt: _toDateTime(map['createdAt']),
    );
  }
}
