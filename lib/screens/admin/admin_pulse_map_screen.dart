import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class AdminPulseMapScreen extends StatefulWidget {
  const AdminPulseMapScreen({super.key});

  @override
  State<AdminPulseMapScreen> createState() => _AdminPulseMapScreenState();
}

class _AdminPulseMapScreenState extends State<AdminPulseMapScreen> {
  final MapController _mapController = MapController();
  final LatLng _kandyCenter = const LatLng(7.2906, 80.6337);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live User Pulse'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<AppUser>>(
        stream: UserService().getActiveUsers(),
        builder: (context, snapshot) {
          final users = snapshot.data ?? [];
          final markers = users
              .where((u) => u.lastLocation != null)
              .map((user) => Marker(
                    point: LatLng(user.lastLocation!.latitude,
                        user.lastLocation!.longitude),
                    width: 40,
                    height: 40,
                    child: _PulseMarker(
                      isAdmin: user.role == 'admin',
                      label: user.displayName.isNotEmpty
                          ? user.displayName
                          : 'User',
                    ),
                  ))
              .toList();

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _kandyCenter,
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.app',
              ),
              MarkerLayer(markers: markers),
            ],
          );
        },
      ),
    );
  }
}

class _PulseMarker extends StatefulWidget {
  final bool isAdmin;
  final String label;

  const _PulseMarker({required this.isAdmin, required this.label});

  @override
  State<_PulseMarker> createState() => _PulseMarkerState();
}

class _PulseMarkerState extends State<_PulseMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isAdmin ? Colors.purple : Colors.blue;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outward pulse rings
            Container(
              width: 40 * _controller.value,
              height: 40 * _controller.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(1 - _controller.value),
              ),
            ),
            // Inner solid dot
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.5),
                    blurRadius: 10,
                    spreadRadius: 2,
                  )
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
