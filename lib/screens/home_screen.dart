import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Liste des items avec leurs images
    final List<HomeMenuItem> menuItems = [
      HomeMenuItem(
        title: 'PH WATER',
        imagePath: 'assets/images/ph.png',
        onTap: () {
          // Navigation vers page pH (à créer)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Page PH WATER')));
        },
      ),
      HomeMenuItem(
        title: 'TURBIDITY WATER',
        imagePath: 'assets/images/turbidity.png',
        onTap: () {
          Navigator.pushNamed(context, '/turbidity');
        },
      ),
      HomeMenuItem(
        title: 'ANTI-CALCAIRE',
        imagePath: 'assets/images/anti.png',
        onTap: () {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Page ANTI-CALCAIRE')));
        },
      ),
      HomeMenuItem(
        title: 'CHLORIT',
        imagePath: 'assets/images/chlorit.png',
        onTap: () {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Page CHLORIT')));
        },
      ),
      HomeMenuItem(
        title: 'CHLORE CHOC',
        imagePath: 'assets/images/chlore choc.png',
        onTap: () {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Page CHLORE CHOC')));
        },
      ),
      HomeMenuItem(
        title: 'CHLORE',
        imagePath: 'assets/images/chlore.png',
        onTap: () {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Page CHLORE')));
        },
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Grille des items
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 45,
                    childAspectRatio: 1,
                  ),
                  itemCount: menuItems.length,
                  itemBuilder: (context, index) {
                    return _buildMenuItem(context, menuItems[index]);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      // Bottom Navigation Bar - Home est sélectionné (index 0)
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildMenuItem(BuildContext context, HomeMenuItem item) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(item.imagePath, fit: BoxFit.cover),
        ),
      ),
    );
  }
}

class HomeMenuItem {
  final String title;
  final String imagePath;
  final VoidCallback onTap;

  HomeMenuItem({
    required this.title,
    required this.imagePath,
    required this.onTap,
  });
}
