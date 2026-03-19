import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../models/place_model.dart';
import '../services/place_service.dart';
import '../widgets/modern_screen_header.dart';
import 'map_screen.dart';
import '../constants/colors.dart';

class SafetyDashboard extends StatefulWidget {
  const SafetyDashboard({super.key});

  @override
  State<SafetyDashboard> createState() => _SafetyDashboardState();
}

class _SafetyDashboardState extends State<SafetyDashboard> {
  final PlaceService _placeService = PlaceService();

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ModernScreenHeader(
                title: 'Safety Dashboard',
                subtitle: 'Emergency Help & Nearby Services',
                icon: Icons.shield_rounded,
                color: customRed,
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLocationSharingCard(),
                    const SizedBox(height: 25),
                    _buildAIGuideCard(), // Added AI Guide card
                    const SizedBox(height: 25), // Added spacing
                    _buildEmergencySection(),
                    const SizedBox(height: 30),
                    _buildNearbyServicesSection(),
                  ],
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "EMERGENCY CONTACTS",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 15),
        _buildContactCard("Police Emergency", "119", Icons.local_police_rounded, Colors.blue),
        _buildContactCard("Ambulance / Suwa Seriya", "1990", Icons.medical_services_rounded, customRed),
        _buildContactCard("Tourist Police", "011-2421052", Icons.security_rounded, Colors.green),
      ],
    );
  }

  Widget _buildContactCard(String title, String number, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(number, style: const TextStyle(color: Colors.grey)),
        trailing: Container(
          decoration: BoxDecoration(
            color: customBlue,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.call, color: Colors.white, size: 20),
            onPressed: () => _makePhoneCall(number),
          ),
        ),
      ),
    );
  }

  Widget _buildNearbyServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "NEARBY EMERGENCY SERVICES",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 15),
        StreamBuilder<List<Place>>(
          stream: _placeService.getPlaces(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            // Filter for hospitals, police, pharmacies
            final services = (snapshot.data ?? []).where((p) => 
              p.category.toLowerCase().contains('hospital') ||
              p.category.toLowerCase().contains('police') ||
              p.category.toLowerCase().contains('pharmacy')
            ).toList();

            if (services.isEmpty) {
              return const Text("No emergency services found nearby.");
            }

            return Column(
              children: services.map((s) => _buildServiceTile(s)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildServiceTile(Place place) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: ListTile(
        title: Text(place.name, style: const TextStyle(fontSize: 14)),
        subtitle: Text(place.location, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.directions, color: customBlue),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MapScreen(targetPlace: place),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocationSharingCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [customBlue, Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: customBlue.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.my_location_rounded, color: Colors.white),
              SizedBox(width: 10),
              Text(
                "YOUR LOCATION",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Text(
            "Share your precise coordinates with emergency services or family.",
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              const coords = "7.2906, 80.6337"; 
              final Uri smsUri = Uri(
                scheme: 'sms',
                path: '',
                query: 'body=Emergency Help Needed! My location: https://www.google.com/maps/search/?api=1&query=$coords',
              );
              if (await canLaunchUrl(smsUri)) {
                await launchUrl(smsUri);
              }
            },
            icon: const Icon(Icons.share_rounded, size: 18),
            label: const Text("Share Live Location"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: customBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIGuideCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: customBlue.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: customBlue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.psychology_rounded, color: customBlue),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Need AI Assistance?", style: TextStyle(fontWeight: FontWeight.bold)),
                Text("Ask our guide for safety tips.", style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              Fluttertoast.showToast(msg: "Please use the AI Guide tab for real-time help.");
            },
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: customBlue),
          )
        ],
      ),
    );
  }
}
