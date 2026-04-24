class StaffModel {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String venueId;
  final String venueCode;
  final bool isApproved;
  final bool isOnDuty;
  final String? fcmToken;

  const StaffModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.venueId,
    required this.venueCode,
    required this.isApproved,
    required this.isOnDuty,
    this.fcmToken,
  });

  bool get isAdmin => role == 'admin';

  factory StaffModel.fromMap(Map<String, dynamic> map) {
    return StaffModel(
      uid: (map['uid'] ?? '') as String,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      role: (map['role'] ?? 'security') as String,
      venueId: (map['venueId'] ?? '') as String,
      venueCode: (map['venueCode'] ?? '') as String,
      isApproved: (map['isApproved'] ?? false) as bool,
      isOnDuty: (map['isOnDuty'] ?? false) as bool,
      fcmToken: map['fcmToken'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'venueId': venueId,
      'venueCode': venueCode,
      'isApproved': isApproved,
      'isOnDuty': isOnDuty,
      'fcmToken': fcmToken,
      'createdAt': DateTime.now(),
    };
  }
}
