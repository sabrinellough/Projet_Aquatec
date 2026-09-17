import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import 'login_screen.dart'; // adapte le chemin si besoin

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _darkMode = false;
  String _unit = 'NTU';

  void _logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _logout(context);
            },
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Paramètres',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // ---- En-tête profil ----
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
                  child: Icon(
                    Icons.person,
                    size: 34,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sabrine',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Voir mon profil',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),

          // ---- Section capteur ----
          _sectionHeader('CAPTEUR & MESURES'),
          _card(
            children: [
              ListTile(
                leading: const Icon(Icons.tune, color: Colors.blueGrey),
                title: const Text('Unité de mesure'),
                trailing: DropdownButton<String>(
                  value: _unit,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'NTU', child: Text('NTU')),
                    DropdownMenuItem(value: 'FNU', child: Text('FNU')),
                  ],
                  onChanged: (v) => setState(() => _unit = v!),
                ),
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.wifi, color: Colors.blueGrey),
                title: const Text('Appareils connectés'),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {},
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.blueGrey,
                ),
                title: const Text("Seuils d'alerte"),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {},
              ),
            ],
          ),

          // ---- Section préférences ----
          _sectionHeader('PRÉFÉRENCES'),
          _card(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.notifications_none,
                  color: Colors.blueGrey,
                ),
                title: const Text('Notifications'),
                value: _notificationsEnabled,
                activeColor: AppTheme.primaryColor,
                onChanged: (v) => setState(() => _notificationsEnabled = v),
              ),
              const Divider(height: 1, indent: 16),
              SwitchListTile(
                secondary: const Icon(
                  Icons.dark_mode_outlined,
                  color: Colors.blueGrey,
                ),
                title: const Text('Mode sombre'),
                value: _darkMode,
                activeColor: AppTheme.primaryColor,
                onChanged: (v) => setState(() => _darkMode = v),
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.language, color: Colors.blueGrey),
                title: const Text('Langue'),
                trailing: const Text(
                  'Français',
                  style: TextStyle(color: Colors.grey),
                ),
                onTap: () {},
              ),
            ],
          ),

          // ---- Section à propos ----
          _sectionHeader('À PROPOS'),
          _card(
            children: [
              ListTile(
                leading: const Icon(Icons.help_outline, color: Colors.blueGrey),
                title: const Text('Aide & support'),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {},
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.blueGrey),
                title: const Text("Version de l'application"),
                trailing: const Text(
                  '1.0.0',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),

          // ---- Déconnexion ----
          const SizedBox(height: 24),
          _card(
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: Colors.red),
                ),
                title: const Text(
                  'Déconnexion',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.red,
                  ),
                ),
                onTap: () => _showLogoutConfirmation(context),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
    );
  }
}
