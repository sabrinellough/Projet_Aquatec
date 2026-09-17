import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../theme/app_theme.dart';
import 'turbidity_screen.dart';

// Palette "piscine" — reprend les tons du fond d'écran d'accueil
const Color _poolDeep = Color(0xFF023047);
const Color _poolMid = Color(0xFF0077B6);
const Color _poolLight = Color(0xFF48CAE4);
const Color _poolFoam = Color(0xFFCAF0F8);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _DeviceSelectionScreenState();
}

class _DeviceSelectionScreenState extends State<LoginScreen> {
  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref();
  List<Map<String, dynamic>> _devices = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _selectedDeviceId;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  void _loadDevices() {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    _databaseRef
        .child('devices')
        .once()
        .then((DatabaseEvent event) {
          final DataSnapshot snapshot = event.snapshot;
          if (snapshot.value != null) {
            final Map<dynamic, dynamic> devicesMap =
                snapshot.value as Map<dynamic, dynamic>;
            setState(() {
              _devices = devicesMap.entries.map((entry) {
                final data = Map<String, dynamic>.from(entry.value as Map);
                data['id'] = entry.key;
                return data;
              }).toList();
              _isLoading = false;
            });
          } else {
            setState(() {
              _isLoading = false;
              _errorMessage = 'Aucun dispositif trouvé';
            });
          }
        })
        .catchError((error) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Erreur de chargement: $error';
          });
        });
  }

  void _selectDevice(String deviceId) {
    setState(() {
      _selectedDeviceId = deviceId;
    });

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TurbidityScreen(deviceId: deviceId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _poolDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Image de fond
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/fond.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Voile dégradé
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xCC023047), // bleu profond, plus opaque en haut
                  Color(0x990077B6),
                  Color(0xB3023047), // ré-assombri en bas pour lisibilité
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),
          // Petites bulles décoratives
          const Positioned(
            top: 90,
            right: 40,
            child: _Bubble(size: 14, opacity: 0.25),
          ),
          const Positioned(
            top: 150,
            right: 90,
            child: _Bubble(size: 8, opacity: 0.18),
          ),
          const Positioned(
            top: 60,
            right: 110,
            child: _Bubble(size: 6, opacity: 0.3),
          ),

          Column(
            children: [
              //En-tête en forme de vague
              ClipPath(
                clipper: _WaveHeaderClipper(),
                child: Container(
                  height: 210,
                  padding: const EdgeInsets.fromLTRB(24, 50, 24, 40),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _poolMid.withOpacity(0.55),
                        _poolLight.withOpacity(0.35),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.15),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AQUATEC',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1.5,
                                shadows: [
                                  Shadow(
                                    offset: Offset(0, 2),
                                    blurRadius: 6,
                                    color: Colors.black45,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Choisissez un dispositif connecté à votre piscine',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _loadDevices,
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        tooltip: 'Actualiser',
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Liste des dispositifs
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : _errorMessage != null
                    ? _StateMessage(
                        icon: Icons.error_outline,
                        message: _errorMessage!,
                        actionLabel: 'Réessayer',
                        onAction: _loadDevices,
                      )
                    : _devices.isEmpty
                    ? _StateMessage(
                        icon: Icons.sensors_off,
                        message: 'Aucun dispositif disponible sur le réseau',
                        actionLabel: 'Actualiser',
                        onAction: _loadDevices,
                      )
                    : RefreshIndicator(
                        onRefresh: () async => _loadDevices(),
                        color: _poolMid,
                        backgroundColor: Colors.white,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: _devices.length,
                          itemBuilder: (context, index) {
                            final device = _devices[index];
                            return _DeviceCard(
                              device: device,
                              onTap: () => _selectDevice(device['id']),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Message d'état (erreur / liste vide) avec icône, texte blanc et bouton
/// d'action, cohérent avec le thème piscine.
class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _StateMessage({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.white.withOpacity(0.85)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                shadows: [
                  Shadow(
                    offset: Offset(0, 2),
                    blurRadius: 4,
                    color: Colors.black45,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(actionLabel),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.18),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Colors.white54),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte "verre dépoli" pour un dispositif détecté.
class _DeviceCard extends StatelessWidget {
  final Map<String, dynamic> device;
  final VoidCallback onTap;

  const _DeviceCard({required this.device, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool isOnline = device['status'] == 'online';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.35)),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Icône du dispositif avec halo dégradé "eau"
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [_poolLight, _poolMid],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Icon(Icons.sensors, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      // Informations du dispositif
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device['device_name'] ?? 'Dispositif sans nom',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ID: ${device['id']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                            Text(
                              'IP: ${device['ip_address'] ?? 'N/A'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Statut en ligne / hors ligne
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isOnline
                                  ? Colors.greenAccent
                                  : Colors.white30,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Petite bulle décorative flottante pour renforcer l'ambiance piscine.
class _Bubble extends StatelessWidget {
  final double size;
  final double opacity;

  const _Bubble({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(opacity),
        border: Border.all(color: Colors.white.withOpacity(opacity + 0.15)),
      ),
    );
  }
}

/// Découpe en vague pour l'en-tête, façon bord de piscine.
class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height,
      size.width * 0.5,
      size.height - 20,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 10,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
