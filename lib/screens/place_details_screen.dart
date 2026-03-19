import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../models/place_model.dart';
import '../models/user_model.dart';
import '../services/place_service.dart';
import '../services/user_service.dart';
import '../services/weather_service.dart';
import '../widgets/place_image_widget.dart';
import '../providers/favorites_provider.dart';
import 'map_screen.dart'; // Needed for View Route navigation

import '../constants/colors.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final Place place;

  const PlaceDetailsScreen({super.key, required this.place});

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  double? _elevation;
  bool _loadingElevation = true;
  final WeatherService _weatherService = WeatherService();
  final UserService _userService = UserService();
  final PlaceService _placeService = PlaceService();
  
  double _userRating = 0;

  @override
  void initState() {
    super.initState();
    _fetchElevation();
    _userRating = widget.place.rating;
  }

  Future<void> _fetchElevation() async {
    try {
      final elev = await _weatherService.fetchElevation(
          widget.place.coordinates.latitude,
          widget.place.coordinates.longitude);
      if (mounted) {
        setState(() {
          _elevation = elev;
          _loadingElevation = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingElevation = false);
      }
    }
  }

  Future<void> _updateRating(double rating) async {
    setState(() => _userRating = rating);
    try {
      await _placeService.updateRating(widget.place.id, rating);
      Fluttertoast.showToast(msg: "Rating updated!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to update rating: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final place = widget.place;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Full Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: Hero(
              tag: 'place_img_${place.id}',
              child: buildPlaceImage(
                place.image,
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Back Button
          Positioned(
            top: 40,
            left: 20,
            child: CircleAvatar(
              backgroundColor: theme.cardColor.withOpacity(0.7),
              child: IconButton(
                icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          // Save Button
          Positioned(
            top: 40,
            right: 20,
            child: Consumer<FavoritesProvider>(
              builder: (context, favorites, _) {
                final isSaved = favorites.isSaved(place.id);
                return CircleAvatar(
                  backgroundColor: theme.cardColor.withOpacity(0.7),
                  child: IconButton(
                    icon: Icon(
                      isSaved ? Icons.favorite : Icons.favorite_border,
                      color: isSaved ? Colors.red : theme.iconTheme.color,
                    ),
                    onPressed: () => favorites.toggleSave(place.id),
                  ),
                );
              },
            ),
          ),
          // Content
          Positioned.fill(
            top: MediaQuery.of(context).size.height * 0.4,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          place.name,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.titleLarge?.color,
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(5, (index) {
                          return GestureDetector(
                            onTap: () => _updateRating(index + 1.0),
                            child: Icon(
                              index < _userRating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: Colors.amber,
                              size: 28,
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: customBlue,
                        size: 18,
                      ),
                      Text(
                        place.location,
                        style: const TextStyle(
                          color: customBlue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_elevation != null) ...[
                        const SizedBox(width: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: customBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: customBlue.withOpacity(0.2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.terrain,
                                color: customBlue,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "${_elevation!.toStringAsFixed(0)}m",
                                style: const TextStyle(
                                  color: customBlue,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "ASL",
                                style: TextStyle(
                                  color: customBlue.withOpacity(0.7),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (_loadingElevation) ...[
                        const SizedBox(width: 16),
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: customBlue,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  // LIVE COMMUNITY PULSE INDICATOR
                  StreamBuilder<int>(
                    stream: _userService.getNearbyUserCount(place.coordinates),
                    builder: (context, snapshot) {
                      final count = snapshot.data ?? 0;
                      String status = 'Quiet';
                      Color statusColor = Colors.green;
                      IconData statusIcon = Icons.person_outline;

                      if (count > 6) {
                        status = 'Crowded';
                        statusColor = Colors.red;
                        statusIcon = Icons.groups;
                      } else if (count > 2) {
                        status = 'Moderately Busy';
                        statusColor = Colors.orange;
                        statusIcon = Icons.people;
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: statusColor.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: statusColor.withOpacity(0.5),
                                    blurRadius: 4,
                                    spreadRadius: 1,
                                  )
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(statusIcon, color: statusColor, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Community Pulse: ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                            Text(
                              status,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '($count active)',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "About",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.description,
                            style: TextStyle(
                              color: theme.textTheme.bodyMedium?.color
                                  ?.withOpacity(0.8),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _CheckInButton(place: place),
                          if (place.history.isNotEmpty) ...[
                            const SizedBox(height: 30),
                            Row(
                              children: [
                                const Icon(Icons.history_edu,
                                    color: Colors.brown, size: 24),
                                const SizedBox(width: 8),
                                Text(
                                  "Cultural History",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: theme.textTheme.titleMedium?.color,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.orange.withOpacity(0.1)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (place.historyImage != null) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: buildPlaceImage(
                                        place.historyImage!,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: 180,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      "Archival Reference",
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic,
                                          color: Colors.grey),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  Text(
                                    place.history,
                                    style: TextStyle(
                                      fontFamily: 'Georgia',
                                      fontSize: 15,
                                      color: theme.textTheme.bodyMedium?.color
                                          ?.withOpacity(0.9),
                                      height: 1.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // View Route Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // Assuming MapScreen is public in map_screen.dart
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MapScreen(targetPlace: place),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: customBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.map),
                      label: const Text(
                        "View Route",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInButton extends StatefulWidget {
  final Place place;
  const _CheckInButton({required this.place});

  @override
  State<_CheckInButton> createState() => _CheckInButtonState();
}

class _CheckInButtonState extends State<_CheckInButton> {
  bool _isCheckingIn = false;
  final UserService _userService = UserService();

  Future<void> _handleCheckIn() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      Fluttertoast.showToast(msg: "Please login to check-in!");
      return;
    }

    setState(() => _isCheckingIn = true);

    try {
      final result = await _userService.checkIn(userId, widget.place);
      if (result['success']) {
        Fluttertoast.showToast(msg: result['message']);
        if (result['newBadges'] != null &&
            (result['newBadges'] as List).isNotEmpty) {
          _showBadgeDialog(result['newBadges'][0].toString());
        }
        setState(() {}); // Rebuild
      } else {
        Fluttertoast.showToast(msg: result['message'].toString());
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Check-in failed: $e");
    } finally {
      setState(() => _isCheckingIn = false);
    }
  }

  void _showBadgeDialog(String badgeName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Column(
          children: [
            Icon(Icons.stars, color: Colors.amber, size: 50),
            SizedBox(height: 10),
            Text("Badge Earned!", textAlign: TextAlign.center),
          ],
        ),
        content: Text(
          "Congratulations! You've earned the '$badgeName' badge for discovering ${widget.place.name}.",
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: customBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text("Awesome!"),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
      future: UserService()
          .getUserById(FirebaseAuth.instance.currentUser?.uid ?? ''),
      builder: (context, snapshot) {
        final user = snapshot.data;
        final hasVisited =
            user?.visitedPlaces.contains(widget.place.id) ?? false;

        if (hasVisited) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text(
                  "Checked In",
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }

        return SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton.icon(
            onPressed: _isCheckingIn ? null : _handleCheckIn,
            icon: _isCheckingIn
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.location_on),
            label: Text(
              _isCheckingIn ? "Checking..." : "Check-in here",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: customBlue,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        );
      },
    );
  }
}
