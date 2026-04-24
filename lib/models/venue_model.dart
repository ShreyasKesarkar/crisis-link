class VenueModel {
  final String venueId;
  final String venueCode;
  final String adminUid;
  final String name;
  final String address;
  final String phoneNumber;
  final String type;
  final double lat;
  final double lng;
  final int radiusMeters;

  const VenueModel({
    required this.venueId,
    required this.venueCode,
    required this.adminUid,
    required this.name,
    required this.address,
    this.phoneNumber = '',
    required this.type,
    required this.lat,
    required this.lng,
    this.radiusMeters = 200,
  });

  static double _toDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int _toInt(dynamic value, {int fallback = 200}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  factory VenueModel.fromMap(String id, Map<String, dynamic> map) {
    return VenueModel(
      venueId: id,
      venueCode: (map['venueCode'] ?? '') as String,
      adminUid: (map['adminUid'] ?? '') as String,
      name: (map['name'] ?? '') as String,
      address: (map['address'] ?? '') as String,
      phoneNumber: (map['phoneNumber'] ?? map['phone'] ?? '') as String,
      type: (map['type'] ?? 'hotel') as String,
      lat: _toDouble(map['lat']),
      lng: _toDouble(map['lng']),
      radiusMeters: _toInt(map['radiusMeters']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'venueCode': venueCode,
      'adminUid': adminUid,
      'name': name,
      'address': address,
      'phoneNumber': phoneNumber,
      'type': type,
      'lat': lat,
      'lng': lng,
      'radiusMeters': radiusMeters,
      'pendingStaff': <String>[],
      'approvedStaff': <String>[adminUid],
      'createdAt': DateTime.now(),
    };
  }
}
