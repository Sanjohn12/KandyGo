import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

import '../models/place_model.dart';
import '../services/place_service.dart';
import '../services/routing_service.dart';
import '../services/weather_service.dart';
import 'place_details_screen.dart';
import '../constants/colors.dart';

class MapScreen extends StatefulWidget {
  final Place? targetPlace;

  const MapScreen({super.key, this.targetPlace});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final MapController _mapController;
  final SearchController _searchController = SearchController();
  CacheStore? _mapCacheStore;

  LatLng _center = const LatLng(7.2906, 80.6337); // Kandy Default
  double _zoom = 13.0;
  bool _isMapReady = false;

  LatLng? _userLocation;
  LatLng? _searchedLocation;
  bool _isLocating = false;
  
  // Route data
  List<LatLng> _routePoints = [];
  double _routeDistanceKm = 0.0;
  TravelMode _travelMode = TravelMode.driving;
  bool _isSosActive = false;
  Place? _nearestHospital;
  Place? _nearestPolice;
  Place? _nearestPharmacy;
  RouteData? _currentRoute;

  final RoutingService _routingService = RoutingService();
  final PlaceService _placeService = PlaceService();
  final WeatherService _weatherService = WeatherService();

  List<Place> _allPlaces = [];
  StreamSubscription<Position>? _positionStreamSubscription;

  double? _temperature;
  int? _weatherCode;
  List<ForecastDay>? _weeklyForecast;
  bool _isWeatherLoading = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initMapCache();

    if (widget.targetPlace != null) {
      _center = widget.targetPlace!.coordinates;
      _searchedLocation = widget.targetPlace!.coordinates;
      _zoom = 15.0;
    }
    _loadPlaces();
    _updateWeather(_center);
  }

  Future<void> _initMapCache() async {
    setState(() {
      _mapCacheStore = MemCacheStore();
    });
  }

  Future<void> _loadPlaces() async {
    _placeService.getPlaces().listen((places) {
      if (mounted) {
        setState(() {
          _allPlaces = places;
        });
      }
    });
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _updateWeather(LatLng location) async {
    if (_isWeatherLoading) return;
    setState(() {
      _isWeatherLoading = true;
    });
    try {
      final weatherData = await _weatherService.fetchWeather(location.latitude, location.longitude);
      final forecastData = await _weatherService.fetchWeeklyForecast(location.latitude, location.longitude);
      
      if (mounted) {
        setState(() {
          _temperature = weatherData.temperature;
          _weatherCode = weatherData.weatherCode;
          _weeklyForecast = forecastData;
        });
      }
      if (mounted) setState(() => _isWeatherLoading = false);
    } catch (e) {
      debugPrint("Weather update error: $e");
      if (mounted) setState(() => _isWeatherLoading = false);
    }
  }

  Future<void> _fetchRoute() async {
    if (_userLocation == null || _searchedLocation == null) return;

    try {
      // 1. Fetch Elevation Gain (Hill-Aware logic)
      double? startElev = await _weatherService.fetchElevation(_userLocation!.latitude, _userLocation!.longitude);
      double? endElev = await _weatherService.fetchElevation(_searchedLocation!.latitude, _searchedLocation!.longitude);
      double? gain;
      if (startElev != null && endElev != null) {
        gain = endElev - startElev;
      }

      // 2. Fetch Route Coordinates & Basic Info
      final routeData = await _routingService.fetchRoute(
        _userLocation!,
        _searchedLocation!,
        _travelMode,
      );

      if (routeData != null) {
        setState(() {
          _routePoints = routeData.points;
          _routeDistanceKm = routeData.distanceKm;
          _currentRoute = RouteData(
            points: routeData.points,
            distanceKm: routeData.distanceKm,
            durationMinutes: routeData.durationMinutes,
            costCar: routeData.costCar,
            costBike: routeData.costBike,
            costTuk: routeData.costTuk,
            co2SavedKg: routeData.co2SavedKg,
            elevationGain: gain,
          );
        });
      }
    } catch (e) {
      debugPrint("Route Fetch Error: $e");
    }
  }

  Future<void> _locateMe() async {
    setState(() => _isLocating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Fluttertoast.showToast(msg: 'Location services are disabled.');
        setState(() => _isLocating = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _isLocating = false);
          return;
        }
      }

      final position = await Geolocator.getCurrentPosition();
      final myLatLng = LatLng(position.latitude, position.longitude);

      if (_isMapReady) _mapController.move(myLatLng, 15.0);

      setState(() {
        _userLocation = myLatLng;
        _center = myLatLng;
        _isLocating = false;
      });

      _startTracking();
      _updateWeather(myLatLng);
      if (_searchedLocation != null) _fetchRoute();
    } catch (e) {
      setState(() => _isLocating = false);
    }
  }

  void _startTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((position) {
      if (mounted) {
        setState(() => _userLocation = LatLng(position.latitude, position.longitude));
        if (_searchedLocation != null && _routePoints.isNotEmpty) _fetchRoute();
      }
    });
  }

  void _performSearch(String query) {
    if (query.trim().isEmpty) return;
    final results = _allPlaces.where((p) => p.name.toLowerCase().contains(query.toLowerCase())).toList();
    if (results.isNotEmpty && _isMapReady) {
      final match = results.first;
      _mapController.move(match.coordinates, 15.0);
      setState(() {
        _center = match.coordinates;
        _searchedLocation = match.coordinates;
      });
      _updateWeather(match.coordinates);
      if (_userLocation != null) _fetchRoute();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<List<LatLng>> polylines = [];
    if (_routePoints.isNotEmpty) polylines.add(_routePoints);

    final List<Marker> markers = [
      ...(_isSosActive ? _allPlaces.where((p) => ['hospital', 'police', 'pharmacy'].any((cat) => p.category.toLowerCase().contains(cat))) : _allPlaces).map((place) {
        final isTarget = _searchedLocation != null && place.coordinates.latitude == _searchedLocation!.latitude && place.coordinates.longitude == _searchedLocation!.longitude;
        return Marker(point: place.coordinates, width: 80, height: 80, child: _buildMarkerIcon(place, isTarget));
      }),
      if (_userLocation != null) Marker(point: _userLocation!, width: 60, height: 60, child: const Icon(Icons.person_pin_circle, color: customBlue, size: 36)),
    ];

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: _center, initialZoom: _zoom, onMapReady: () => setState(() => _isMapReady = true)),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                tileProvider: _mapCacheStore != null ? CachedTileProvider(store: _mapCacheStore!) : null,
              ),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines.map((p) => Polyline(points: p, strokeWidth: 5.0, color: customBlue.withOpacity(0.8))).toList()),
              MarkerLayer(markers: markers),
            ],
          ),
          _buildSosButton(),
          _buildSearchOverlay(),
          _buildWeatherOverlay(),
          _buildLocateMeButton(),
          if (_userLocation != null && _searchedLocation != null) ...[
            _buildMobilitySelector(),
            _buildRouteInfoChip(),
          ],
          if (_isSosActive) _buildEmergencyDashboard(),
        ],
      ),
    );
  }

  Widget _buildMarkerIcon(Place place, bool isTarget) {
     return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => PlaceDetailsScreen(place: place))),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isTarget) TweenAnimationBuilder<double>(tween: Tween(begin: 1.0, end: 1.4), duration: const Duration(seconds: 1), builder: (context, value, child) => Container(width: 40 * value, height: 40 * value, decoration: BoxDecoration(color: Colors.red.withOpacity(0.4 * (1.5 - value)), shape: BoxShape.circle))),
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: isTarget ? Colors.red : Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(16), border: Border.all(color: isTarget ? Colors.redAccent : Colors.white, width: 2)), child: Icon(_getCategoryIcon(place.category), color: isTarget ? Colors.white : customBlue, size: 20)),
        ],
      ),
    );
  }
  
  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'nature': return Icons.nature_people;
      case 'temple': return Icons.temple_hindu;
      case 'museum': return Icons.museum;
      case 'city': return Icons.location_city;
      case 'park': return Icons.park;
      case 'hotel': return Icons.hotel;
      default: return Icons.location_on;
    }
  }

  Widget _buildLocateMeButton() => Positioned(bottom: 100, right: 20, child: FloatingActionButton(heroTag: 'locate_me', onPressed: _isLocating ? null : _locateMe, backgroundColor: Colors.white, child: _isLocating ? const CircularProgressIndicator() : const Icon(Icons.my_location, color: customBlue)));
  Widget _buildSosButton() => Positioned(bottom: 170, right: 20, child: FloatingActionButton(heroTag: 'sos_button', onPressed: _toggleSosMode, backgroundColor: _isSosActive ? Colors.red : Colors.white, child: Icon(_isSosActive ? Icons.close : Icons.sos, color: _isSosActive ? Colors.white : Colors.red)));

  void _toggleSosMode() {
    setState(() {
      _isSosActive = !_isSosActive;
      if (_isSosActive) {
        _nearestHospital = _findNearestByCategory('Hospital');
        _nearestPolice = _findNearestByCategory('Police');
        _nearestPharmacy = _findNearestByCategory('Pharmacy');
      }
    });
  }

  Place? _findNearestByCategory(String category) {
    if (_userLocation == null || _allPlaces.isEmpty) return null;
    final emer = _allPlaces.where((p) => p.category.toLowerCase().contains(category.toLowerCase())).toList();
    if (emer.isEmpty) return null;
    const Distance distance = Distance();
    emer.sort((a,b) => distance.as(LengthUnit.Meter, _userLocation!, a.coordinates).compareTo(distance.as(LengthUnit.Meter, _userLocation!, b.coordinates)));
    return emer.first;
  }

  Widget _buildMobilitySelector() {
    return Positioned(bottom: 110, left: 20, right: 20, child: Center(child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(30)), child: Row(mainAxisSize: MainAxisSize.min, children: [
        _buildMobilityItem(TravelMode.driving, Icons.directions_car),
        _buildMobilityItem(TravelMode.cycling, Icons.directions_bike),
        _buildMobilityItem(TravelMode.walking, Icons.directions_walk),
      ]))));
  }

  Widget _buildMobilityItem(TravelMode mode, IconData icon) {
    bool isSelected = _travelMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() => _travelMode = mode);
        _fetchRoute();
      },
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: isSelected ? customBlue : Colors.transparent, borderRadius: BorderRadius.circular(25)), child: Row(children: [Icon(icon, color: isSelected ? Colors.white : Colors.grey, size: 18), if (isSelected) Text(mode.name, style: const TextStyle(color: Colors.white, fontSize: 11))])),
    );
  }

  Widget _buildEmergencyDashboard() {
    return Positioned(top: 150, left: 20, right: 20, child: Column(children: [
      if (_nearestHospital != null) _buildEmergencyItem('Hospital', _nearestHospital!, Colors.red),
      if (_nearestPolice != null) _buildEmergencyItem('Police', _nearestPolice!, Colors.blue),
      if (_nearestPharmacy != null) _buildEmergencyItem('Pharmacy', _nearestPharmacy!, Colors.orange),
    ]));
  }

  Widget _buildEmergencyItem(String label, Place place, Color color) {
    return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: color.withOpacity(0.5))), child: Row(children: [
      Icon(Icons.emergency, color: color),
      const SizedBox(width: 12),
      Text(place.name),
      const Spacer(),
      IconButton(icon: Icon(Icons.directions, color: color), onPressed: () { setState(() { _searchedLocation = place.coordinates; _isSosActive = false; }); _fetchRoute(); }),
    ]));
  }

  Widget _buildRouteInfoChip() {
    if (_currentRoute == null) return const SizedBox.shrink();

    final cost = _travelMode == TravelMode.driving 
        ? "Car: Rs. ${_currentRoute!.costCar?.toStringAsFixed(0)} | Tuk: Rs. ${_currentRoute!.costTuk?.toStringAsFixed(0)}"
        : "CO2 Saved: ${_currentRoute!.co2SavedKg?.toStringAsFixed(2)} kg";
    
    final elevation = _currentRoute!.elevationGain ?? 0;
    final isSteep = elevation > 20 && _travelMode == TravelMode.walking;

    return Positioned(
      bottom: 40,
      left: 20,
      right: 20,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 5))
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_routeDistanceKm.toStringAsFixed(1)} km | ${_currentRoute!.durationMinutes.toStringAsFixed(0)} mins',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      cost,
                      style: TextStyle(color: Colors.green.shade700, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                if (_currentRoute!.elevationGain != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: elevation > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          elevation > 0 ? Icons.trending_up : Icons.trending_down,
                          size: 14,
                          color: elevation > 0 ? Colors.orange : Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${elevation.abs().toStringAsFixed(0)}m',
                          style: TextStyle(
                            color: elevation > 0 ? Colors.orange : Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (isSteep) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.red.withOpacity(0.1)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Steep Climb Alert! Consider a Tuk-Tuk for this route.",
                        style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _travelMode = TravelMode.driving);
                        _fetchRoute();
                      },
                      child: const Text("Switch", style: TextStyle(fontSize: 12)),
                    )
                  ],
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildSearchOverlay() {
    return Positioned(top: 50, left: 20, right: 20, child: SearchAnchor(searchController: _searchController, builder: (ctx, ctrl) => SearchBar(controller: ctrl, hintText: 'Search...', onTap: () => ctrl.openView(), onSubmitted: _performSearch), suggestionsBuilder: (ctx, ctrl) => _allPlaces.where((p) => p.name.toLowerCase().contains(ctrl.text.toLowerCase())).map((p) => ListTile(title: Text(p.name), onTap: () { ctrl.closeView(p.name); _performSearch(p.name); })).toList()));
  }

  Widget _buildWeatherOverlay() {
    if (_temperature == null) return const SizedBox.shrink();

    // Rain detection (Open-Meteo codes)
    final isRaining = [51, 53, 55, 61, 63, 65, 80, 81, 82].contains(_weatherCode);

    return Positioned(
      top: 115,
      right: 20,
      child: GestureDetector(
        onTap: () => _showWeatherForecastDialog(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.85),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 10)
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isRaining ? Icons.umbrella_rounded : Icons.wb_sunny_rounded,
                    color: isRaining ? Colors.blue : Colors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_temperature?.toStringAsFixed(1)}°C',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            if (isRaining && _travelMode == TravelMode.walking) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: const Text(
                  "☔ Rain detected. Carry an umbrella!",
                  style: TextStyle(
                      color: Colors.blue,
                      fontSize: 10,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showWeatherForecastDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        contentPadding: EdgeInsets.zero,
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [customBlue, Color(0xFF1E88E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Kandy Forecast",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(Icons.calendar_month, color: Colors.white70, size: 16),
                      SizedBox(width: 8),
                      Text(
                        "Next 7 Days Outlook",
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Flexible(
              child: _weeklyForecast != null 
                ? _buildForecastList(_weeklyForecast!)
                : FutureBuilder<List<ForecastDay>>(
                    future: _weatherService.fetchWeeklyForecast(
                        _center.latitude, _center.longitude),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(color: customBlue),
                        );
                      }
                      if (snapshot.hasError || !snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(20.0),
                          child: Text("Unable to load forecast at this time."),
                        );
                      }
                      return _buildForecastList(snapshot.data!);
                    },
                  ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildForecastList(List<ForecastDay> forecast) {
    return ListView.separated(
      shrinkWrap: false,
      padding: const EdgeInsets.all(20),
      itemCount: forecast.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final day = forecast[index];
        final dateStr = index == 0 ? "Today" : 
                        index == 1 ? "Tomorrow" : 
                        "${day.date.day}/${day.date.month}";
        
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 75,
                child: Text(
                  dateStr,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              _getWeatherIcon(day.weatherCode),
              const Expanded(child: SizedBox()),
              Text(
                '${day.maxTemp.toStringAsFixed(0)}°',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 15),
              Text(
                '${day.minTemp.toStringAsFixed(0)}°',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _getWeatherIcon(int code) {
    IconData icon;
    Color color;
    if (code == 0) {
      icon = Icons.wb_sunny_rounded;
      color = Colors.orange;
    } else if (code <= 3) {
      icon = Icons.wb_cloudy_rounded;
      color = Colors.grey;
    } else if (code >= 51 && code <= 67) {
      icon = Icons.beach_access_rounded;
      color = Colors.blue;
    } else if (code >= 71 && code <= 86) {
      icon = Icons.ac_unit_rounded;
      color = Colors.lightBlueAccent;
    } else {
      icon = Icons.thunderstorm_rounded;
      color = Colors.indigo;
    }
    return Icon(icon, color: color, size: 20);
  }
}
