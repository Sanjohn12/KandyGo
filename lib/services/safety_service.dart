import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/safety_alert_model.dart';

class SafetyService {
  final CollectionReference _alertsCollection =
      FirebaseFirestore.instance.collection('safety_alerts');

  // Broadcast a new alert
  Future<void> broadcastAlert(String message, String category) async {
    final user = FirebaseAuth.instance.currentUser;
    final alert = SafetyAlert(
      id: '', // Firestore will generate this
      message: message,
      category: category,
      timestamp: DateTime.now(),
      adminName: user?.displayName ?? 'Admin',
      isActive: true,
    );

    await _alertsCollection.add(alert.toFirestore());
  }

  // Get stream of active alerts for admins to manage
  Stream<List<SafetyAlert>> getActiveAlerts() {
    return _alertsCollection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final alerts =
          snapshot.docs.map((doc) => SafetyAlert.fromFirestore(doc)).toList();
      alerts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return alerts;
    });
  }

  // Get stream of the latest active alert for all users
  Stream<SafetyAlert?> getLatestAlert() {
    return _alertsCollection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final alerts =
            snapshot.docs.map((doc) => SafetyAlert.fromFirestore(doc)).toList();
        alerts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return alerts.first;
      }
      return null;
    });
  }

  // Stop/Deactivate an alert
  Future<void> deactivateAlert(String alertId) async {
    await _alertsCollection.doc(alertId).update({'isActive': false});
  }

  // Stop all broadcasts (Emergency)
  Future<void> clearAllAlerts() async {
    final activeAlerts =
        await _alertsCollection.where('isActive', isEqualTo: true).get();
    for (var doc in activeAlerts.docs) {
      await doc.reference.update({'isActive': false});
    }
  }
}
