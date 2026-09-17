import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  //déclaration des variables

  String? selectedDeviceId;

  List<String> deviceIds = [];

  List<TurbidityRecord> turbidityHistory = [];

  bool isLoading = true;

  // Seuils de turbidité (NTU), alignés sur la logique utilisée côté
  // capteur/ESP (voir turbidity_screen.dart / firmware) :
  //   < 1000        -> Eau très trouble   (critique)
  //   1000 - 1499    -> Eau légèrement trouble
  //   1500 - 1999    -> Eau claire
  //   >= 2000        -> Eau très claire (idéal)
  // Ici, PLUS la valeur est haute, MEILLEURE est l'eau.
  static const double criticalThreshold = 1000.0; // seuil d'alerte
  static const double lightlyTurbidThreshold = 1500.0;
  static const double clearThreshold = 2000.0;

  // Seuil utilisé pour la ligne pointillée du graphique et le comptage
  // des alertes : en dessous, l'eau est considérée trouble/critique.
  static const double turbidityThreshold = criticalThreshold;

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  // ============================================================
  // CHARGER LES DEVICES DEPUIS FIRESTORE
  // ============================================================

  Future<void> _loadDevices() async {
    try {
      setState(() {
        isLoading = true;
      });

      // Les documents "devices/{id}" n'ont pas de champs propres — ils ne
      // servent que de parents à la sous-collection "history". Une requête
      // collection('devices').get() ne les voit donc pas.
      // collectionGroup('history') interroge directement toutes les
      // sous-collections "history", peu importe leur profondeur, et on en
      // déduit la liste des devices à partir de l'ID du document parent.
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collectionGroup('history')
          .get();

      final Set<String> idSet = {};

      for (final doc in snapshot.docs) {
        final String? deviceId = doc.reference.parent.parent?.id;

        if (deviceId != null) {
          idSet.add(deviceId);
        }
      }

      final List<String> ids = idSet.toList()..sort();

      if (!mounted) return;

      setState(() {
        deviceIds = ids;

        // Si l'appareil précédemment sélectionné n'existe plus dans la
        // nouvelle liste, on réinitialise pour éviter le crash du
        // DropdownButton (valeur absente des items).
        if (selectedDeviceId != null && !deviceIds.contains(selectedDeviceId)) {
          selectedDeviceId = null;
        }

        if (deviceIds.isNotEmpty) {
          selectedDeviceId ??= deviceIds.first;
        }
      });

      if (selectedDeviceId != null) {
        await _loadTurbidityHistory(selectedDeviceId!);
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement des devices : $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  // ============================================================
  // CHARGER L'HISTORIQUE DE TURBIDITÉ
  // ============================================================

  Future<void> _loadTurbidityHistory(String deviceId) async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      turbidityHistory.clear();
    });

    try {
      // On récupère les 200 mesures les PLUS RÉCENTES : tri décroissant
      // + limit(300), puis on les remettra dans l'ordre chronologique
      // (ascendant) juste après pour l'affichage du graphique.
      const int maxRecords = 300;

      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('devices')
          .doc(deviceId)
          .collection('history')
          .orderBy('timestamp', descending: true)
          .limit(maxRecords)
          .get();

      final List<TurbidityRecord> records = [];

      for (final doc in snapshot.docs) {
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // --------------------------------------------------------
        // TIMESTAMP
        // --------------------------------------------------------

        final Timestamp? timestamp = data['timestamp'] as Timestamp?;

        final DateTime dateTime = timestamp?.toDate() ?? DateTime.now();

        // --------------------------------------------------------
        // TURBIDITÉ
        // --------------------------------------------------------

        final double turbidity = (data['turbidity'] as num?)?.toDouble() ?? 0.0;

        // --------------------------------------------------------
        // TENSION
        // --------------------------------------------------------

        final double voltage = (data['voltage'] as num?)?.toDouble() ?? 0.0;

        // --------------------------------------------------------
        // STATUT
        // --------------------------------------------------------

        final String status = data['status']?.toString() ?? 'N/A';

        // --------------------------------------------------------
        // AJOUT DE LA MESURE
        // --------------------------------------------------------

        records.add(
          TurbidityRecord(
            timestamp: dateTime,
            turbidity: turbidity,
            voltage: voltage,
            status: status,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        // La requête Firestore a trié du plus récent au plus ancien
        // (descending: true) pour limiter aux 200 dernières mesures.
        // On inverse ici pour réafficher le graphique dans l'ordre
        // chronologique normal (ancien → récent, gauche → droite).
        turbidityHistory = records.reversed.toList();
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur lors du chargement de l\'historique : $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  // ============================================================
  // STATISTIQUES
  // ============================================================

  double get _minTurbidity {
    if (turbidityHistory.isEmpty) return 0;

    return turbidityHistory
        .map((record) => record.turbidity)
        .reduce((a, b) => a < b ? a : b);
  }

  double get _maxTurbidity {
    if (turbidityHistory.isEmpty) return 0;

    return turbidityHistory
        .map((record) => record.turbidity)
        .reduce((a, b) => a > b ? a : b);
  }

  double get _avgTurbidity {
    if (turbidityHistory.isEmpty) return 0;

    final double sum = turbidityHistory.fold(
      0.0,
      (sum, record) => sum + record.turbidity,
    );

    return sum / turbidityHistory.length;
  }

  int get _numberOfMeasurements {
    return turbidityHistory.length;
  }

  // Nombre de mesures en zone critique (eau très trouble)
  int get _alertCount {
    return turbidityHistory
        .where((record) => record.turbidity < criticalThreshold)
        .length;
  }

  // ============================================================
  // ANALYSE GLOBALE
  // ============================================================
  //
  // Reprend exactement les mêmes paliers que la classification utilisée
  // côté capteur : plus la valeur est haute, plus l'eau est claire.

  String get _globalAnalysis {
    if (turbidityHistory.isEmpty) {
      return 'Aucune donnée disponible';
    }

    return _statusForValue(_avgTurbidity);
  }

  String _statusForValue(double value) {
    if (value < criticalThreshold) {
      return 'Eau très trouble';
    } else if (value < lightlyTurbidThreshold) {
      return 'Eau légèrement trouble';
    } else if (value < clearThreshold) {
      return 'Eau claire';
    } else {
      return 'Eau très claire';
    }
  }

  // ============================================================
  // COULEUR DE L'ANALYSE
  // ============================================================

  Color get _analysisColor {
    if (turbidityHistory.isEmpty) {
      return Colors.grey;
    }

    if (_avgTurbidity < criticalThreshold) {
      return Colors.redAccent;
    } else if (_avgTurbidity < lightlyTurbidThreshold) {
      return Colors.orange;
    } else if (_avgTurbidity < clearThreshold) {
      return Colors.lightGreen;
    } else {
      return Colors.green;
    }
  }

  // FORMAT DATE

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  // INTERFACE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ======================================================
          // IMAGE DE FOND
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/fond.jpeg'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // ======================================================
          // FILTRE SOMBRE
          // ======================================================
          Container(color: Colors.black.withOpacity(0.60)),

          // ======================================================
          // CONTENU
          // ======================================================
          SafeArea(
            child: Column(
              children: [
                // ==================================================
                // HEADER
                // ==================================================
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),

                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Historique',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),

                            Text(
                              'Rapports de Turbidité',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bouton actualiser
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        onPressed: () {
                          if (selectedDeviceId != null) {
                            _loadTurbidityHistory(selectedDeviceId!);
                          } else {
                            _loadDevices();
                          }
                        },
                      ),
                    ],
                  ),
                ),

                // ==================================================
                // SELECTEUR DE DEVICE
                // ==================================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.30)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedDeviceId,
                        isExpanded: true,
                        dropdownColor: Colors.grey[850],
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Colors.white,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),

                        items: deviceIds.map((String deviceId) {
                          return DropdownMenuItem<String>(
                            value: deviceId,
                            child: Text('Device : $deviceId'),
                          );
                        }).toList(),

                        onChanged: (String? newValue) {
                          if (newValue == null) return;

                          setState(() {
                            selectedDeviceId = newValue;
                          });

                          _loadTurbidityHistory(newValue);
                        },
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // STATISTIQUES
                // ==================================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _buildStatCard(
                        'Min',
                        '${_minTurbidity.toStringAsFixed(1)} NTU',
                        Icons.trending_down,
                        Colors.blue,
                      ),

                      const SizedBox(width: 8),

                      _buildStatCard(
                        'Moy',
                        '${_avgTurbidity.toStringAsFixed(1)} NTU',
                        Icons.trending_flat,
                        Colors.orange,
                      ),

                      const SizedBox(width: 8),

                      _buildStatCard(
                        'Max',
                        '${_maxTurbidity.toStringAsFixed(1)} NTU',
                        Icons.trending_up,
                        Colors.red,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // ==================================================
                // NOMBRE DE MESURES + ALERTES
                // ==================================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          'Mesures',
                          '$_numberOfMeasurements',
                          Icons.analytics,
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: _buildInfoCard(
                          'Alertes',
                          '$_alertCount',
                          Icons.warning_amber_rounded,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // ==================================================
                // ANALYSE
                // ==================================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _analysisColor.withOpacity(0.60),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _avgTurbidity < criticalThreshold
                              ? Icons.warning
                              : Icons.check_circle,
                          color: _analysisColor,
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Analyse',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),

                              Text(
                                _globalAnalysis,
                                style: TextStyle(
                                  color: _analysisColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Text(
                          '${_avgTurbidity.toStringAsFixed(1)} NTU',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // GRAPHIQUE
                // ==================================================
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.30)),
                    ),
                    child: isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        : turbidityHistory.isEmpty
                        ? const Center(
                            child: Text(
                              'Aucune donnée disponible',
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Titre
                              const Text(
                                'Évolution de la turbidité',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 3),

                              Text(
                                'Données enregistrées dans Firebase Firestore',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.60),
                                  fontSize: 11,
                                ),
                              ),

                              const SizedBox(height: 15),

                              // Graphique
                              Expanded(child: LineChart(_buildLineChartData())),

                              const SizedBox(height: 10),

                              // Légende
                              Row(
                                children: [
                                  Container(
                                    width: 25,
                                    height: 3,
                                    color: AppTheme.primaryColor,
                                  ),

                                  const SizedBox(width: 5),

                                  const Text(
                                    'Turbidité',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),

                                  const SizedBox(width: 20),

                                  Container(
                                    width: 25,
                                    height: 2,
                                    color: Colors.redAccent,
                                  ),

                                  const SizedBox(width: 5),

                                  const Text(
                                    'Seuil',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),

      // ==========================================================
      // NAVIGATION
      // ==========================================================
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
    );
  }

  // ============================================================
  // CARTE STATISTIQUE
  // ============================================================

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.20)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),

            const SizedBox(height: 3),

            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),

            const SizedBox(height: 2),

            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CARTE INFORMATIVE
  // ============================================================

  Widget _buildInfoCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 22),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),

                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // GRAPHIQUE FL_CHART

  LineChartData _buildLineChartData() {
    if (turbidityHistory.isEmpty) {
      return LineChartData();
    }

    // ------------------------------------------------------------
    // Création des points à partir des données Firestore
    // ------------------------------------------------------------

    final List<FlSpot> spots = turbidityHistory.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.turbidity);
    }).toList();

    // ------------------------------------------------------------
    // CALCUL AUTOMATIQUE DE L'ÉCHELLE Y
    // ------------------------------------------------------------

    final double minValue = _minTurbidity;
    final double maxValue = _maxTurbidity;

    final double range = maxValue - minValue;

    final double margin = range > 0 ? range * 0.20 : 1.0;

    // CORRIGÉ : num.clamp() renvoie un `num`, pas un `double` — l'assigner
    // directement à une variable `double` ne compile pas en null safety
    // strict. On utilise math.max à la place.
    final double minY = math.max(0.0, minValue - margin);

    double maxY = maxValue + margin;

    // S'assurer que le seuil est visible
    if (turbidityThreshold > maxY) {
      maxY = turbidityThreshold + margin;
    }

    // ------------------------------------------------------------
    // INTERVALLE DE LA GRILLE
    // ------------------------------------------------------------

    double interval = range > 0 ? range / 5 : 1;

    if (interval <= 0) {
      interval = 1;
    }

    // ------------------------------------------------------------
    // BORNE X (CORRIGÉ : évite minX == maxX quand il n'y a qu'une
    // seule mesure, ce qui peut faire planter fl_chart)
    // ------------------------------------------------------------

    final double maxX = turbidityHistory.length > 1
        ? (turbidityHistory.length - 1).toDouble()
        : 1.0;

    // ------------------------------------------------------------
    // GRAPHIQUE
    // ------------------------------------------------------------

    return LineChartData(
      minX: 0,
      maxX: maxX,

      minY: minY,
      maxY: maxY,

      // ==========================================================
      // GRILLE
      // ==========================================================
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,

        getDrawingHorizontalLine: (value) {
          return FlLine(color: Colors.white.withOpacity(0.10), strokeWidth: 1);
        },
      ),

      // ==========================================================
      // TITRES DES AXES
      // ==========================================================
      titlesData: FlTitlesData(
        // --------------------------------------------------------
        // AXE Y
        // --------------------------------------------------------
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 45,

            getTitlesWidget: (value, meta) {
              return Text(
                value.toStringAsFixed(1),
                style: const TextStyle(color: Colors.white70, fontSize: 9),
              );
            },
          ),
        ),

        // --------------------------------------------------------
        // AXE X
        // --------------------------------------------------------
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 45,

            interval: turbidityHistory.length > 5
                ? (turbidityHistory.length / 5).ceil().toDouble()
                : 1,

            getTitlesWidget: (value, meta) {
              final int index = value.toInt();

              if (index >= 0 && index < turbidityHistory.length) {
                final DateTime date = turbidityHistory[index].timestamp;

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${date.day}/${date.month}\n'
                    '${date.hour.toString().padLeft(2, '0')}:'
                    '${date.minute.toString().padLeft(2, '0')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 8),
                  ),
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),

        // --------------------------------------------------------
        // AXE SUPÉRIEUR
        // --------------------------------------------------------
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),

        // --------------------------------------------------------
        // AXE DROIT
        // --------------------------------------------------------
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),

      // ==========================================================
      // BORDURE
      // ==========================================================
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: Colors.white.withOpacity(0.20)),
      ),

      // ==========================================================
      // COURBES
      // ==========================================================
      lineBarsData: [
        // --------------------------------------------------------
        // COURBE TURBIDITÉ
        // --------------------------------------------------------
        LineChartBarData(
          spots: spots,

          isCurved: true,

          curveSmoothness: 0.25,

          color: AppTheme.primaryColor,

          barWidth: 3,

          isStrokeCapRound: true,

          // ------------------------------------------------------
          // POINTS
          // ------------------------------------------------------
          dotData: FlDotData(
            show: true,

            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: 4,
                color: Colors.white,
                strokeWidth: 2,
                strokeColor: AppTheme.primaryColor,
              );
            },
          ),

          // ------------------------------------------------------
          // ZONE SOUS LA COURBE
          // ------------------------------------------------------
          belowBarData: BarAreaData(
            show: true,
            color: AppTheme.primaryColor.withOpacity(0.15),
          ),
        ),

        // --------------------------------------------------------
        // LIGNE DE SEUIL
        // --------------------------------------------------------
        LineChartBarData(
          spots: [
            FlSpot(0, turbidityThreshold),
            FlSpot(maxX, turbidityThreshold),
          ],

          isCurved: false,

          color: Colors.redAccent,

          barWidth: 2,

          // Ligne en pointillés
          dashArray: [8, 5],

          dotData: const FlDotData(show: false),

          belowBarData: BarAreaData(show: false),
        ),
      ],

      // ==========================================================
      // INTERACTION AVEC LE GRAPHIQUE
      // ==========================================================
      lineTouchData: LineTouchData(
        enabled: true,

        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
            return touchedBarSpots.map((barSpot) {
              final int index = barSpot.x.toInt();

              // Ligne du seuil
              if (barSpot.barIndex == 1) {
                return LineTooltipItem(
                  'Seuil : '
                  '${turbidityThreshold.toStringAsFixed(1)} NTU',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }

              // Mesure réelle
              if (index >= 0 && index < turbidityHistory.length) {
                final TurbidityRecord record = turbidityHistory[index];

                final DateTime date = record.timestamp;

                return LineTooltipItem(
                  '${record.turbidity.toStringAsFixed(2)} NTU\n'
                  'Tension : '
                  '${record.voltage.toStringAsFixed(2)} V\n'
                  'Statut : ${record.status}\n'
                  '${_formatDate(date)} '
                  '${_formatTime(date)}',

                  const TextStyle(color: Colors.white, fontSize: 11),
                );
              }

              return null;
            }).toList();
          },
        ),
      ),
    );
  }
}

// ==================================================================
// MODÈLE DES DONNÉES DE TURBIDITÉ

class TurbidityRecord {
  final DateTime timestamp;
  final double turbidity;
  final double voltage;
  final String status;

  TurbidityRecord({
    required this.timestamp,
    required this.turbidity,
    required this.voltage,
    required this.status,
  });
}
