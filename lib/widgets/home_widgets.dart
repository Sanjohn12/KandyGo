import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../models/place_model.dart';
import '../widgets/place_image_widget.dart';
import '../screens/place_details_screen.dart';
import '../providers/favorites_provider.dart';
import '../constants/colors.dart';

class ModernHeader extends StatelessWidget {
  const ModernHeader({super.key});

  String _getUserName() {
    final user = FirebaseAuth.instance.currentUser;
    String? name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    String? email = user?.email;
    if (email != null && email.contains('@')) {
      final prefix = email.split('@').first;
      return prefix[0].toUpperCase() + prefix.substring(1);
    }
    return 'Traveler';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${_getUserName()}!',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Explore Kandy',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: customBlue,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          Builder(
            builder: (context) => GestureDetector(
              onTap: () => Scaffold.of(context).openEndDrawer(),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: customBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.menu_rounded,
                  color: customBlue,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ModernSearchBar extends StatelessWidget {
  final SearchController controller;
  final List<Place> allPlaces;

  const ModernSearchBar({
    super.key,
    required this.controller,
    required this.allPlaces,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SearchAnchor(
        searchController: controller,
        builder: (context, controller) {
          return Container(
            height: 56,
            padding: const EdgeInsets.only(left: 16, right: 8),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.search_rounded, color: Colors.grey[400], size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onTap: () => controller.openView(),
                    decoration: InputDecoration(
                      hintText: 'Search places, temples...',
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.tune_rounded, color: customBlue),
                ),
              ],
            ),
          );
        },
        suggestionsBuilder: (context, controller) {
          final query = controller.text.toLowerCase();
          final filtered = allPlaces
              .where((place) => place.name.toLowerCase().contains(query))
              .toList();

          return filtered.map((place) => ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: buildPlaceImage(place.image, width: 40, height: 40),
                ),
                title: Text(place.name),
                subtitle: Text(place.location),
                onTap: () => controller.closeView(place.name),
              ));
        },
      ),
    );
  }
}

class ModernCategoryList extends StatelessWidget {
  final Function(String) onCategorySelected;
  final String selectedCategory;

  const ModernCategoryList({
    super.key,
    required this.onCategorySelected,
    required this.selectedCategory,
  });

  final List<Map<String, dynamic>> _categories = const [
    {'name': 'All', 'icon': Icons.apps_rounded},
    {'name': 'Temples', 'icon': Icons.temple_buddhist_rounded},
    {'name': 'Nature', 'icon': Icons.forest_rounded},
    {'name': 'City', 'icon': Icons.location_city_rounded},
    {'name': 'Food', 'icon': Icons.restaurant_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final name = category['name'] as String;
          final isSelected = selectedCategory == name;

          return GestureDetector(
            onTap: () => onCategorySelected(name),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(colors: [customBlue, Color(0xFF1E88E5)])
                    : null,
                color: isSelected ? null : theme.cardColor,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                      color: isSelected
                          ? customBlue.withOpacity(0.3)
                          : Colors.black.withOpacity(0.05),
                      blurRadius: isSelected ? 10 : 5,
                      offset: Offset(0, isSelected ? 5 : 2)),
                ],
              ),
              child: Row(
                children: [
                  Icon(category['icon'],
                      color: isSelected ? Colors.white : Colors.grey[600],
                      size: 20),
                  const SizedBox(width: 8),
                  Text(name,
                      style: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey[600],
                          fontWeight: FontWeight.w600,
                          fontSize: 15)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ModernSectionSliver extends StatelessWidget {
  final String title;
  final List<Place> places;
  final IconData icon;

  const ModernSectionSliver({
    super.key,
    required this.title,
    required this.places,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) {
      return const SliverToBoxAdapter(
          child: Center(
              child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Text("No places found."))));
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Row(
              children: [
                Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: customBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: customBlue, size: 20)),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.75,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => ModernLocationCard(place: places[index]),
              childCount: places.length,
            ),
          ),
        ),
      ],
    );
  }
}

class ModernLocationCard extends StatefulWidget {
  final Place place;
  const ModernLocationCard({super.key, required this.place});

  @override
  State<ModernLocationCard> createState() => _ModernLocationCardState();
}

class _ModernLocationCardState extends State<ModernLocationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _animationController.forward(),
      onTapUp: (_) => _animationController.reverse(),
      onTapCancel: () => _animationController.reverse(),
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (c) => PlaceDetailsScreen(place: widget.place))),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 12,
                  child: Stack(
                    children: [
                      Hero(
                        tag: 'place_img_${widget.place.id}',
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20)),
                          child: buildPlaceImage(widget.place.image),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Consumer<FavoritesProvider>(
                          builder: (context, favorites, _) {
                            final isSaved = favorites.isSaved(widget.place.id);
                            return GestureDetector(
                              onTap: () => favorites.toggleSave(widget.place.id),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.8),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isSaved
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isSaved ? Colors.red : Colors.grey,
                                  size: 18,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (widget.place.isHiddenGem)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                                color: Colors.amber,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4)
                                ]),
                            child: const Row(
                              children: [
                                Icon(Icons.stars, color: Colors.white, size: 10),
                                SizedBox(width: 4),
                                Text(
                                  "HIDDEN GEM",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ),
              Expanded(
                flex: 8,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.place.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on,
                              color: customBlue, size: 12),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(widget.place.location,
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.star, color: Colors.amber, size: 12),
                          const SizedBox(width: 2),
                          Text(
                            widget.place.rating.toString(),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
