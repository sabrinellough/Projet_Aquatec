import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BottomNavBars extends StatelessWidget {
  final int currentIndex;

  const BottomNavBars({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.grey[100],
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: Colors.grey[400],
        showSelectedLabels: false,
        showUnselectedLabels: false,
        iconSize: 28,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.water_drop_outlined),
            activeIcon: Icon(Icons.water_drop),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.article_outlined),
            activeIcon: Icon(Icons.article),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_active_outlined),
            activeIcon: Icon(Icons.notifications),
            label: '',
          ),
        ],
        onTap: (index) {
          // Éviter de re-naviguer si on est déjà sur la page
          if (index == currentIndex) return;

          switch (index) {
            case 0:
              // Home → reste sur la même page
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/home',
                (route) => false,
              );
              break;
            case 1:
              // Turbidity Water
              Navigator.pushNamed(context, '/turbidity');
              break;
            case 2:
              // Reports / Logs
              Navigator.pushNamed(context, '/reports');
              break;
            case 3:
              // Settings
              Navigator.pushNamed(context, '/settings');
              break;
            case 4:
              // notifications
              Navigator.pushNamed(context, '/notifications');
              break;
          }
        },
      ),
    );
  }
}
