import 'package:flutter/material.dart';
import '../models/place_model.dart';
import '../services/place_service.dart';
import '../widgets/home_widgets.dart';
import '../widgets/skeleton_loader.dart';
import '../constants/colors.dart';

class HomeContentScreen extends StatefulWidget {
  const HomeContentScreen({super.key});

  @override
  State<HomeContentScreen> createState() => _HomeContentScreenState();
}

class _HomeContentScreenState extends State<HomeContentScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final PlaceService _placeService = PlaceService();
  final SearchController _searchController = SearchController();
  late Stream<List<Place>> _placesStream;

  @override
  void initState() {
    super.initState();
    _placesStream = _placeService.getPlaces();
    _searchController.addListener(_handleSearchControllerChange);
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchControllerChange);
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchControllerChange() {
    if (_searchQuery != _searchController.text.toLowerCase()) {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    }
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Place>>(
      stream: _placesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const HomeScreenSkeleton();
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final allPlaces = snapshot.data ?? [];
        final filteredPlaces = _filterPlaces(allPlaces);

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            const SliverAppBar(
              expandedHeight: 120,
              floating: true,
              pinned: false,
              backgroundColor: Colors.transparent,
              elevation: 0,
              automaticallyImplyLeading: false,
              flexibleSpace: FlexibleSpaceBar(
                background: ModernHeader(),
              ),
            ),
            SliverToBoxAdapter(
              child: ModernSearchBar(
                controller: _searchController,
                allPlaces: allPlaces,
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverCategoryDelegate(
                child: ModernCategoryList(
                  onCategorySelected: _onCategorySelected,
                  selectedCategory: _selectedCategory,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.only(top: 10, bottom: 100),
              sliver: filteredPlaces.isEmpty
                  ? SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Center(
                          child: Text(
                            _searchQuery.isNotEmpty
                                ? "No places found matching your search."
                                : "No places available in this category.",
                            style: const TextStyle(color: customBlue, fontSize: 16),
                          ),
                        ),
                      ),
                    )
                  : ModernSectionSliver(
                      title: _selectedCategory == 'All'
                          ? 'Popular Places'
                          : '$_selectedCategory Locations',
                      places: filteredPlaces,
                      icon: _getCategoryIcon(_selectedCategory),
                    ),
            ),
          ],
        );
      },
    );
  }

  List<Place> _filterPlaces(List<Place> places) {
    List<Place> filtered = places;
    if (_selectedCategory != 'All') {
      filtered = filtered.where((p) => p.category.toLowerCase().contains(_selectedCategory.toLowerCase())).toList();
    }
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((place) {
        final name = place.name.toLowerCase();
        final desc = place.description.toLowerCase();
        final locName = place.location.toLowerCase();
        return name.contains(_searchQuery) ||
            desc.contains(_searchQuery) ||
            locName.contains(_searchQuery);
      }).toList();
    }
    return filtered;
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Temples': return Icons.temple_buddhist;
      case 'Nature': return Icons.forest;
      case 'City': return Icons.location_city;
      case 'Food': return Icons.restaurant;
      default: return Icons.explore;
    }
  }
}

class _SliverCategoryDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _SliverCategoryDelegate({required this.child});

  @override double get minExtent => 70.0;
  @override double get maxExtent => 70.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor.withOpacity(shrinkOffset > 0 ? 0.9 : 1.0),
      alignment: Alignment.center,
      child: child,
    );
  }

  @override bool shouldRebuild(_SliverCategoryDelegate oldDelegate) => true;
}

class HomeScreenSkeleton extends StatelessWidget {
  const HomeScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ModernHeader(),
          const SizedBox(height: 20),
          ModernSearchBar(controller: SearchController(), allPlaces: const []),
          const SizedBox(height: 25),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: List.generate(5, (index) => SkeletonLoader.categoryItem()),
            ),
          ),
          const SizedBox(height: 15),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: SkeletonLoader(width: 200, height: 30),
          ),
          const SizedBox(height: 15),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: List.generate(3, (index) => SkeletonLoader.locationCard()),
            ),
          ),
        ],
      ),
    );
  }
}
