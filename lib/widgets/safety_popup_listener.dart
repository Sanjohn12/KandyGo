import 'package:flutter/material.dart';
import '../../services/safety_service.dart';
import '../../models/safety_alert_model.dart';
import '../../main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class SafetyPopupListener extends StatefulWidget {
  final Widget child;
  const SafetyPopupListener({super.key, required this.child});

  @override
  State<SafetyPopupListener> createState() => _SafetyPopupListenerState();
}

class _SafetyPopupListenerState extends State<SafetyPopupListener> {
  final SafetyService _safetyService = SafetyService();
  String? _lastDismissedAlertId;
  StreamSubscription? _alertSubscription;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _alertSubscription?.cancel();
    super.dispose();
  }

  void _startListening() {
    _alertSubscription = _safetyService.getLatestAlert().listen((alert) {
      if (alert != null) {
        if (alert.id != _lastDismissedAlertId) {
          _showAlert(alert);
        }
      }
    });
  }

  void _showAlert(SafetyAlert alert) {
    // We use WidgetsBinding to show the alert after the current frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final navContext = MyApp.navigatorKey.currentContext;
      if (navContext == null) return;

      showDialog(
        context: navContext,
        barrierDismissible: false,
        builder: (context) => _SafetyAlertDialog(
          alert: alert,
          onDismiss: () {
            setState(() {
              _lastDismissedAlertId = alert.id;
            });
            Navigator.of(navContext).pop();
          },
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          if (_alertSubscription == null) {
            _startListening();
          }
        } else {
          _alertSubscription?.cancel();
          _alertSubscription = null;
        }
        return widget.child;
      },
    );
  }
}

class _SafetyAlertDialog extends StatelessWidget {
  final SafetyAlert alert;
  final VoidCallback onDismiss;

  const _SafetyAlertDialog({required this.alert, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final color = _getCategoryColor(alert.category);
    final icon = _getCategoryIcon(alert.category);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: EdgeInsets.zero,
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
      title: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 10),
            const Text(
              'SAFETY ALERT',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            alert.message,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 15),
          Text(
            'Sent by ${alert.adminName}',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onDismiss,
          child: Text(
            'DISMISS',
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'traffic':
        return Colors.orange;
      case 'weather':
        return Colors.blue;
      case 'hazard':
        return Colors.red;
      default:
        return Colors.indigo;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'traffic':
        return Icons.traffic;
      case 'weather':
        return Icons.wb_cloudy;
      case 'hazard':
        return Icons.warning;
      default:
        return Icons.campaign;
    }
  }
}
