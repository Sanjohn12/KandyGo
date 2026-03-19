import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Modular Screen Imports
import 'home_content_screen.dart';
import 'map_screen.dart';
import 'ai_guide_screen.dart';
import 'saved_places_screen.dart';
import 'budget_screen.dart';
import 'community_screen.dart';
import 'safety_dashboard.dart';
import 'impact_screen.dart';

// Widget Imports
import '../widgets/modern_bottom_nav_bar.dart';
import '../widgets/app_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // List of screens for bottom navigation
  late final List<Widget> _screens = [
    const HomeContentScreen(),
    const MapScreen(),
    AIGuideScreen(onViewMap: () => _onItemTapped(1)),
    const SavedPlacesScreen(),
    const BudgetTrackerScreen(),
    CommunityScreen(currentUserId: _getUserId()),
    const SafetyDashboard(),
    const ImpactScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  String _getUserId() {
    return FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // Stack for Glassmorphic Nav Bar to overlay
      body: Stack(
        children: [
          IndexedStack(index: _selectedIndex, children: _screens),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Visibility(
              visible: MediaQuery.of(context).viewInsets.bottom == 0,
              child: ModernBottomNavBar(
                selectedIndex: _selectedIndex,
                onTap: _onItemTapped,
              ),
            ),
          ),
        ],
      ),
      endDrawer: const AppDrawer(),
      extendBody: true, // Crucial for Glassmorphism
    );
  }
}
