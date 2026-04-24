class NearbyVenue {
  final String venueId;
  final String venueCode;
  final String name;
  final String address;
  final String phoneNumber;
  final String type;
  final double lat;
  final double lng;
  final int radiusMeters;
  final double distanceMeters;

  const NearbyVenue({
    required this.venueId,
    required this.venueCode,
    required this.name,
    required this.address,
    required this.phoneNumber,
    required this.type,
    required this.lat,
    required this.lng,
    required this.radiusMeters,
    required this.distanceMeters,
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

  factory NearbyVenue.fromMap(Map<String, dynamic> map) {
    return NearbyVenue(
      venueId: (map['venueId'] ?? '') as String,
      venueCode: (map['venueCode'] ?? '') as String,
      name: (map['name'] ?? 'Unnamed Venue') as String,
      address: (map['address'] ?? '') as String,
      phoneNumber: (map['phoneNumber'] ?? '') as String,
      type: (map['type'] ?? 'hotel') as String,
      lat: _toDouble(map['lat']),
      lng: _toDouble(map['lng']),
      radiusMeters: _toInt(map['radiusMeters']),
      distanceMeters: _toDouble(map['distanceMeters']),
    );
  }
}