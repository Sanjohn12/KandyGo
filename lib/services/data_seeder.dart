import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/place_model.dart';
import 'external_data_service.dart';
import 'dart:math';

// This is a one-time script that can be called from main.dart or a button to seed data
class DataSeeder {
  static bool _shouldCancelSeeding = false;

  static void stopSeeding() {
    _shouldCancelSeeding = true;
  }

  static Future<void> seedData() async {
    if (FirebaseAuth.instance.currentUser == null) {
      debugPrint('DataSeeder: User not authenticated. Skipping seeding.');
      return;
    }
    final FirebaseFirestore db = FirebaseFirestore.instance;
    final collection = db.collection('places');

    // Check if data already exists to avoid duplicates
    final snapshot = await collection.limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      debugPrint('Data already seeded. Skipping.');
      return;
    }

    final List<Map<String, dynamic>> initialData = [
      {
        'name': 'Temple of the Tooth Relic',
        'location': 'Kandy, 1.2km',
        'rating': 4.9,
        'description':
            'The Sri Dalada Maligawa or the Temple of the Sacred Tooth Relic is a Buddhist temple in the city of Kandy, Sri Lanka.',
        'latitude': 7.2936,
        'longitude': 80.6413,
        'image': 'assets/images/templeoftooth.jpeg',
        'category': 'Temples',
        'source': 'manual',
      },
      {
        'name': 'Sigiriya Rock Fortress',
        'location': 'Dambulla, 12km',
        'rating': 5.0,
        'description':
            'Sigiriya or Sinhagiri is an ancient rock fortress located in the northern Matale District near the town of Dambulla.',
        'latitude': 7.9570,
        'longitude': 80.7603,
        'image': 'assets/images/sigiriya.jpeg',
        'category': 'Temples',
        'source': 'manual',
      },
      {
        'name': 'Royal Botanical Gardens',
        'location': 'Peradeniya, 5km',
        'rating': 4.7,
        'description':
            'Royal Botanic Gardens, Peradeniya are about 5.5 km to the west of the city of Kandy in the Central Province of Sri Lanka.',
        'latitude': 7.2689,
        'longitude': 80.5964,
        'image': 'assets/images/garden.jpeg',
        'category': 'Nature',
        'source': 'manual',
      },
      {
        'name': 'Udawatta Kele Sanctuary',
        'location': 'Kandy, 2km',
        'rating': 4.6,
        'description':
            'A historic forest reserve on a hill-ridge in the city of Kandy. It is famous for its extensive avifauna.',
        'latitude': 7.2989,
        'longitude': 80.6425,
        'image': 'assets/images/sanctuary.jpeg',
        'category': 'Nature',
        'source': 'manual',
        'isHiddenGem': true,
      },
      {
        'name': 'Kandy Lake',
        'location': 'City Centre',
        'rating': 4.5,
        'description':
            'Kandy Lake, also known as Kiri Muhuda or the Sea of Milk, is an artificial lake in the heart of the hill city of Kandy.',
        'latitude': 7.2931,
        'longitude': 80.6403,
        'image': 'assets/images/kandylake.jpeg',
        'category': 'City',
        'source': 'manual',
      },
      {
        'name': 'The Empire Cafe',
        'location': 'Temple Street',
        'rating': 4.5,
        'description':
            'A charming cafe located in a colonial building, serving a mix of Sri Lankan and Western dishes.',
        'latitude': 7.2940,
        'longitude': 80.6400,
        'image': 'assets/images/cafe.jpeg',
        'category': 'Food',
        'source': 'manual',
        'isHiddenGem': true,
      },
    ];

    for (var data in initialData) {
      await collection.add(data);
    }
    debugPrint('Seeding complete.');
  }

  static Future<void> seedFromOSM() async {
    final FirebaseFirestore db = FirebaseFirestore.instance;
    final collection = db.collection('places');
    final externalService = ExternalDataService();

    debugPrint('Starting OSM Smart Seed...');
    _shouldCancelSeeding = false;

    // 1. Fetch live data from OSM
    final List<Place> osmPlaces = await externalService.fetchKandyPOIs();
    if (osmPlaces.isEmpty) {
      debugPrint('No OSM data found or error occurred.');
      return;
    }

    // 2. Fetch existing places for deduplication
    final existingSnapshot = await collection.get();
    final List<Place> existingPlaces = existingSnapshot.docs
        .map((doc) => Place.fromFirestore(doc.data(), doc.id))
        .toList();

    int addedCount = 0;
    int skippedCount = 0;

    // 3. Smart Deduplication Logic
    for (var osmPlace in osmPlaces) {
      if (_shouldCancelSeeding) {
        debugPrint('OSM Seeding cancelled by user.');
        break;
      }
      bool isDuplicate = false;

      for (var existing in existingPlaces) {
        // Rule 1: Same External ID (Fastest)
        if (existing.externalId == osmPlace.externalId &&
            existing.externalId != null) {
          isDuplicate = true;
          break;
        }

        // Rule 2: Proximity Check (~20m) and Similar Name
        final double distance = _calculateDistance(
          existing.coordinates.latitude,
          existing.coordinates.longitude,
          osmPlace.coordinates.latitude,
          osmPlace.coordinates.longitude,
        );

        if (distance < 20) {
          isDuplicate = true;
          debugPrint(
              'Skipping "${osmPlace.name}" - Too close to "${existing.name}"');
          break;
        }
      }

      if (!isDuplicate) {
        await collection.add(osmPlace.toFirestore());
        addedCount++;
      } else {
        skippedCount++;
      }
    }

    debugPrint(
        'OSM Smart Seed Finished: $addedCount added, $skippedCount skipped.');
  }

  // Haversine formula for distance in meters
  static double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295;
    const c = cos;
    final a = 0.5 -
        c((lat2 - lat1) * p) / 2 +
        c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
    return 12742000 *
        asin(sqrt(a)); // 12742 is diameter of earth in km (* 1000 for m)
  }

  static Future<void> clearOSMData() async {
    final FirebaseFirestore db = FirebaseFirestore.instance;
    final collection = db.collection('places');

    final snapshot = await collection.where('source', isEqualTo: 'osm').get();

    int deletedCount = 0;
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
      deletedCount++;
    }

    debugPrint('Cleared $deletedCount OSM records.');
  }
}
