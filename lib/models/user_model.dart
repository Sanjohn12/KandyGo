import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String id;
  final String email;
  final String displayName;
  final String role;
  final DateTime createdAt;
  final bool isOnline;
  final DateTime lastSeen;
  final GeoPoint? lastLocation;
  final List<String> visitedPlaces;
  final List<Map<String, dynamic>> earnedBadges;
  final double co2Saved;

  AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.createdAt,
    this.isOnline = false,
    DateTime? lastSeen,
    this.lastLocation,
    this.visitedPlaces = const [],
    this.earnedBadges = const [],
    this.co2Saved = 0.0,
  }) : lastSeen = lastSeen ?? DateTime.now();

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return AppUser(
      id: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      role: data['role'] ?? 'user',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isOnline: data['isOnline'] ?? false,
      lastSeen: data['lastSeen'] != null
          ? (data['lastSeen'] as Timestamp).toDate()
          : DateTime.now(),
      lastLocation: data['lastLocation'] != null
          ? data['lastLocation'] as GeoPoint
          : null,
      visitedPlaces: List<String>.from(data['visitedPlaces'] ?? []),
      earnedBadges: List<Map<String, dynamic>>.from(data['earnedBadges'] ?? []),
      co2Saved: (data['co2Saved'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'isOnline': isOnline,
      'lastSeen': Timestamp.fromDate(lastSeen),
      'lastLocation': lastLocation,
      'visitedPlaces': visitedPlaces,
      'earnedBadges': earnedBadges,
      'co2Saved': co2Saved,
    };
  }
}
