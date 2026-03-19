import 'package:cloud_firestore/cloud_firestore.dart';

class SafetyAlert {
  final String id;
  final String message;
  final String category; // traffic, weather, hazard, info
  final DateTime timestamp;
  final String adminName;
  final bool isActive;

  SafetyAlert({
    required this.id,
    required this.message,
    required this.category,
    required this.timestamp,
    required this.adminName,
    this.isActive = true,
  });

  factory SafetyAlert.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SafetyAlert(
      id: doc.id,
      message: data['message'] ?? '',
      category: data['category'] ?? 'info',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      adminName: data['adminName'] ?? 'Admin',
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'message': message,
      'category': category,
      'timestamp': Timestamp.fromDate(timestamp),
      'adminName': adminName,
      'isActive': isActive,
    };
  }
}
