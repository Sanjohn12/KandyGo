import 'package:flutter/material.dart';
import '../services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class PresenceTracker extends StatefulWidget {
  final Widget child;

  const PresenceTracker({super.key, required this.child});

  @override
  State<PresenceTracker> createState() => _PresenceTrackerState();
}

class _PresenceTrackerState extends State<PresenceTracker>
    with WidgetsBindingObserver {
  final UserService _userService = UserService();
  Timer? _locationTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setUserOnline();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _setUserOffline();
    }
  }

  void _setUserOnline() {
    if (FirebaseAuth.instance.currentUser != null) {
      _userService.updateUserPresence(true);
      _startLocationUpdates();
    }
  }

  void _setUserOffline() {
    if (FirebaseAuth.instance.currentUser != null) {
      _userService.updateUserPresence(false);
      _locationTimer?.cancel();
    }
  }

  void _startLocationUpdates() {
    _locationTimer?.cancel();
    // Update immediately
    _updateLocation();
    // Then every 5 minutes
    _locationTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _updateLocation();
    });
  }

  Future<void> _updateLocation() async {
    try {
      if (FirebaseAuth.instance.currentUser == null) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
        );
        await _userService.updateUserLocation(position);
      }
    } catch (e) {
      debugPrint('Error updating location for heatmap: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen for auth changes to set online when user logs in
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          _setUserOnline();
        }
        return widget.child;
      },
    );
  }
}
