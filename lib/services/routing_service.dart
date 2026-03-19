import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';

enum TravelMode { walking, cycling, driving }

class RouteData {
  final List<LatLng> points;
  final double distanceKm;
  final double durationMinutes;
  final double? costCar;
  final double? costBike;
  final double? costTuk;
  final double? co2SavedKg;
  final double? elevationGain;

  RouteData({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
    this.costCar,
    this.costBike,
    this.costTuk,
    this.co2SavedKg,
    this.elevationGain,
  });
}

class RoutingService {
  final String _apiKey = AppConfig.orsApiKey;
  final String _baseUrl = 'https://api.openrouteservice.org/v2/directions';

  // --- Travel Cost Estimation Constants (LKR) ---
  static const double fuelPricePerLiter = 370.0; // Sri Lanka Petrol 92 Octane
  static const double mileageCar = 15.0; // km/L
  static const double mileageBike = 40.0; // km/L
  static const double mileageTuk = 25.0; // km/L
  static const double co2EmissionPerKm =
      0.15; // kg of CO2 per km for a standard car

  String _getProfile(TravelMode mode) {
    switch (mode) {
      case TravelMode.walking:
        return 'foot-walking';
      case TravelMode.cycling:
        return 'cycling-regular';
      case TravelMode.driving:
        return 'driving-car';
    }
  }

  Future<RouteData?> fetchRoute(
      LatLng start, LatLng end, TravelMode mode) async {
    final profile = _getProfile(mode);

    // Using V2 GET endpoint
    // Removed specific radiuses to allow ORS to use default snapping logic which is more resilient
    String urlString = '$_baseUrl/$profile?'
        'api_key=$_apiKey&'
        'start=${start.longitude},${start.latitude}&'
        'end=${end.longitude},${end.latitude}';

    // CORS bypass for Web development. 
    // Note: cors-anywhere requires a temporary access click at https://cors-anywhere.herokuapp.com/corsdemo
    if (kIsWeb) {
      urlString = 'https://cors-anywhere.herokuapp.com/' + urlString;
    }

    final url = Uri.parse(urlString);

    try {
      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json, application/geo+json, application/gpx+xml, img/png; charset=utf-8',
          'Content-Type': 'application/json; charset=utf-8',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['features'] == null || (data['features'] as List).isEmpty) {
          debugPrint('ORS Warning: No features found for $profile.');
          return null;
        }

        final feature = data['features'][0];
        final geometry = feature['geometry'];
        
        if (geometry == null || geometry['coordinates'] == null) {
          debugPrint('ORS Error: Missing geometry in response');
          return null;
        }

        final coordsList = geometry['coordinates'] as List;
        final properties = feature['properties']['summary'];
        final distanceKm = (properties['distance'] as num).toDouble() / 1000.0;

        if (coordsList.isEmpty) {
          debugPrint('ORS Warning: Geometry coordinates list is empty');
          return null;
        }

        // Robust parsing: use .toDouble() on individual components to avoid 'int' vs 'double' cast errors
        final List<LatLng> points = coordsList.map((coord) {
          final List c = coord as List;
          return LatLng(
            (c[1] as num).toDouble(), 
            (c[0] as num).toDouble()
          );
        }).toList();

        double? costCar;
        double? costBike;
        double? costTuk;
        double? co2SavedKg;

        if (mode == TravelMode.driving) {
          costCar = (distanceKm / mileageCar) * fuelPricePerLiter;
          costBike = (distanceKm / mileageBike) * fuelPricePerLiter;
          costTuk = (distanceKm / mileageTuk) * fuelPricePerLiter;
        } else {
          co2SavedKg = distanceKm * co2EmissionPerKm;
        }

        return RouteData(
          points: points,
          distanceKm: distanceKm,
          durationMinutes: (properties['duration'] as num).toDouble() / 60.0,
          costCar: costCar,
          costBike: costBike,
          costTuk: costTuk,
          co2SavedKg: co2SavedKg,
        );
      } else {
        // Log more specific error details
        final errorMsg = 'ORS API error ${response.statusCode}: ${response.body}';
        debugPrint(errorMsg);
        
        if (response.statusCode == 403 && kIsWeb) {
          debugPrint('TIP: If on Web, you may need to visit https://cors-anywhere.herokuapp.com/corsdemo and click "Request temporary access"');
        }
        
        return null;
      }
    } catch (e) {
      debugPrint('Error fetching ORS route: $e');
      return null;
    }
  }
}
