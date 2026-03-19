import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/place_model.dart';
import '../services/place_service.dart';
import '../providers/favorites_provider.dart';
import '../widgets/modern_screen_header.dart';
import '../widgets/place_image_widget.dart';
import 'place_details_screen.dart';

import '../constants/colors.dart';

class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({super.key});

  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  final PlaceService _placeService = PlaceService();

  @override
  Widget build(BuildContext context) {
    final favorites = Provider.of<FavoritesProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Place>>(
          stream: _placeService.getPlaces(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                children: [
                  const ModernScreenHeader(
                    title: 'Saved Places',
                    subtitle: 'Your favorite Kandy spots',
                    icon: Icons.bookmark_rounded,
                    color: customRed,
                  ),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              );
            }

            final allPlaces = snapshot.data ?? [];
            final savedPlaces = allPlaces
                .where((p) => favorites.isSaved(p.id))
                .toList();

            return Column(
              children: [
                const ModernScreenHeader(
                  title: 'Saved Places',
                  subtitle: 'Your favorite Kandy spots',
                  icon: Icons.bookmark_rounded,
                  color: customRed,
                ),
                Expanded(
                  child: savedPlaces.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: savedPlaces.length,
                          itemBuilder: (context, index) {
                            return _buildSavedPlaceCard(savedPlaces[index]);
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border_rounded,
              size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No saved places yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Explore Kandy and heart your favorite spots!',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedPlaceCard(Place place) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: buildPlaceImage(place.image, width: 60, height: 60),
        ),
        title: Text(
          place.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(place.location, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaceDetailsScreen(place: place),
            ),
          );
        },
      ),
    );
  }
}
