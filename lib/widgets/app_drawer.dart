import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';
import '../services/user_service.dart';
import '../models/user_model.dart';
import '../screens/login_screen.dart';

import '../constants/colors.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  String _language = 'English';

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

  String _getUserEmail() {
    return FirebaseAuth.instance.currentUser?.email ?? 'No Email';
  }

  String _getUserInitial() {
    final name = _getUserName();
    return name.isNotEmpty ? name[0].toUpperCase() : '👤';
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Fluttertoast.showToast(msg: "Logged out successfully!");
    if (context.mounted) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  void _showEditNameDialog() {
    final TextEditingController nameController =
        TextEditingController(text: _getUserName());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(hintText: "Enter new name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                await FirebaseAuth.instance.currentUser
                    ?.updateDisplayName(nameController.text);
                if (!context.mounted) return;
                Navigator.pop(context);
                if (mounted) setState(() {});
                Fluttertoast.showToast(msg: "Name updated!");
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: customBlue),
            SizedBox(width: 10),
            Text('About Kandy Go'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Kandy Go is your premium urban companion for exploring the historic city of Kandy, Sri Lanka.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 15),
              Divider(),
              SizedBox(height: 10),
              Text(
                'Fuel & Cost Calculation:',
                style:
                    TextStyle(fontWeight: FontWeight.bold, color: customBlue),
              ),
              SizedBox(height: 8),
              Text('Our cost estimates are based on current Sri Lankan averages:'),
              SizedBox(height: 10),
              Text('• Petrol: Rs. 370.00 / Liter'),
              Text('• Car: 15 km/L | Bike: 40 km/L | Tuk: 25 km/L'),
              SizedBox(height: 15),
              Text(
                'Sustainability:',
                style:
                    TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
              ),
              SizedBox(height: 8),
              Text('CO2 tracking at 0.15kg per km saved.'),
              SizedBox(height: 10),
              Text('Version: 1.0.0+1',
                  style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: customBlue)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return Drawer(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    _getUserInitial(),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                accountName: Text(
                  _getUserName(),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                accountEmail: Text(_getUserEmail()),
              ),
              FutureBuilder<AppUser?>(
                future: UserService()
                    .getUserById(FirebaseAuth.instance.currentUser?.uid ?? ''),
                builder: (context, snapshot) {
                  final badges = snapshot.data?.earnedBadges ?? [];
                  if (badges.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Text("My Badges (${badges.length})",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.grey)),
                      ),
                      SizedBox(
                        height: 70,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          itemCount: badges.length,
                          itemBuilder: (context, index) {
                            final badge = badges[index];
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Tooltip(
                                message:
                                    "${badge['name']}: ${badge['description']}",
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.amber.withOpacity(0.1),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.amber
                                                .withOpacity(0.3)),
                                      ),
                                      child: Text(badge['icon'] ?? '🏅',
                                          style: const TextStyle(fontSize: 20)),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(badge['name']?.split(' ').first ?? '',
                                        style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const Divider(),
                    ],
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Name'),
                onTap: _showEditNameDialog,
              ),
              SwitchListTile(
                secondary: Icon(themeProvider.isDarkMode
                    ? Icons.dark_mode
                    : Icons.light_mode),
                title: const Text('Dark Mode'),
                value: themeProvider.isDarkMode,
                onChanged: (value) {
                  themeProvider.toggleTheme();
                  Fluttertoast.showToast(
                    msg: value ? "Dark mode enabled" : "Light mode enabled",
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: const Text('Language'),
                subtitle: Text(_language),
                onTap: () {
                  setState(() {
                    _language = _language == 'English' ? 'Sinhala' : 'English';
                  });
                  Fluttertoast.showToast(msg: "Language switched to $_language");
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About App'),
                onTap: () {
                  Navigator.pop(context);
                  _showAboutDialog();
                },
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title:
                    const Text('Logout', style: TextStyle(color: Colors.red)),
                onTap: () => _logout(context),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}
