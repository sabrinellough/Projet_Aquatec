import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bars.dart';
import '../widgets/gauge_widget.dart';

class TurbidityScreen extends StatefulWidget {
  /// ID du device à surveiller (clé sous "devices/" dans Realtime Database).
  final String deviceId;

  /// Valeur maximale de l'échelle de la gauge (NTU). À calibrer selon
  /// votre capteur.
  final double gaugeMaxValue;

  const TurbidityScreen({
    super.key,
    required this.deviceId,
    this.gaugeMaxValue = 3000,
  });

  @override
  State<TurbidityScreen> createState() => _TurbidityScreenState();
}

class _TurbidityScreenState extends State<TurbidityScreen> {
  late final DatabaseReference _ref;
  Timer? _timer;

  double? _turbidity;
  double? _voltage;
  String? _deviceName;
  String? _time;
  String? _status;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ref = FirebaseDatabase.instance.ref('devices/${widget.deviceId}');
    _fetchOnce(); // premier chargement immédiat
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _fetchOnce());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Lit une fois les valeurs du device depuis Realtime Database, met à jour
  /// l'affichage, puis archive la lecture dans Cloud Firestore.
  Future<void> _fetchOnce() async {
    try {
      final snapshot = await _ref.get();

      if (!snapshot.exists) {
        if (mounted) {
          setState(() {
            _error = 'Aucune donnée trouvée pour "${widget.deviceId}"';
            _isLoading = false;
          });
        }
        return;
      }

      final data = Map<String, dynamic>.from(snapshot.value as Map);

      if (mounted) {
        setState(() {
          _turbidity = (data['turbidity'] as num?)?.toDouble();
          _voltage = (data['voltage'] as num?)?.toDouble();
          _deviceName = data['device_name']?.toString() ?? widget.deviceId;
          _time = data['time']?.toString();
          _status = data['status']?.toString();
          _isLoading = false;
          _error = null;
        });
      }

      // -----------------------------------------------------------------
      //  ENVOI ET STOCKAGE DANS CLOUD FIRESTORE
      // -----------------------------------------------------------------
      await FirebaseFirestore.instance
          .collection('devices')
          .doc(widget.deviceId)
          .collection('history') // Sous-collection d'historique
          .add({
            'turbidity': _turbidity,
            'voltage': _voltage,
            'status': _status,
            'timestamp': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Erreur de lecture : $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Turbidity Water',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            _buildInfoHeader(),
            const SizedBox(height: 100),
            if (_isLoading && _turbidity == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(),
              )
            else
              GaugeWidget(
                value: _turbidity ?? 0,
                maxValue: widget.gaugeMaxValue,
                unit: 'NTU',
              ),
            const SizedBox(height: 20),
            if (_status != null) _buildWaterStatus(_status!),
            const SizedBox(height: 30),
          ],
        ),
      ),
      // Bottom Nav Bar avec index 1 (Turbidity sélectionné)
      bottomNavigationBar: const BottomNavBars(currentIndex: 1),
    );
  }

  /// Bandeau d'information au-dessus de la gauge : ID de la carte,
  /// date/heure de la dernière mesure, et voltage.
  Widget _buildInfoHeader() {
    if (_error != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade400, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _error!,
                style: TextStyle(color: Colors.red.shade700, fontSize: 12),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.developer_board,
                color: AppTheme.primaryColor,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _deviceName ?? widget.deviceId,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_status != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _status!,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.green.shade700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _infoChip(Icons.badge_outlined, widget.deviceId),
              const SizedBox(width: 10),
              _infoChip(
                Icons.bolt_outlined,
                _voltage != null ? '${_voltage!.toStringAsFixed(2)} V' : '--',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.access_time, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(
                _time ?? '--',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const Spacer(),
              // Petit indicateur discret confirmant le rafraîchissement auto
              Icon(Icons.sync, size: 12, color: Colors.grey.shade400),
              const SizedBox(width: 3),
              Text(
                'auto • 10s',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppTheme.primaryColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Affiche l'état de l'eau (ex: "Eau très claire", "Eau trouble") sous la
  /// gauge, avec une couleur et une icône qui varient selon la sévérité
  /// détectée dans le texte du statut.
  Widget _buildWaterStatus(String status) {
    final style = _statusStyle(status);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Container(
        key: ValueKey(status),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: style.color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: style.color.withOpacity(0.35), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: style.color.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(style.icon, color: style.color, size: 22),
            const SizedBox(width: 10),
            Text(
              status,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: style.color,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _StatusStyle _statusStyle(String status) {
    final s = status.toLowerCase();

    if (s.contains('très claire') || s.contains('excellente')) {
      return _StatusStyle(Colors.teal.shade600, Icons.water_drop);
    }
    if (s.contains('claire') || s.contains('bonne')) {
      return _StatusStyle(Colors.blue.shade600, Icons.water_drop_outlined);
    }
    if (s.contains('trouble') || s.contains('modérée')) {
      return _StatusStyle(Colors.orange.shade700, Icons.warning_amber_rounded);
    }
    if (s.contains('boueuse') ||
        s.contains('mauvaise') ||
        s.contains('pollu')) {
      return _StatusStyle(Colors.red.shade600, Icons.dangerous_outlined);
    }
    return _StatusStyle(Colors.grey.shade600, Icons.info_outline);
  }
}

/// Couleur + icône associées à un état de l'eau.
class _StatusStyle {
  final Color color;
  final IconData icon;
  const _StatusStyle(this.color, this.icon);
}
