import 'package:flutter/material.dart';
import '../models/notification_data.dart';

class NotificationDetailScreen extends StatelessWidget {
  final NotificationData notification;

  const NotificationDetailScreen({super.key, required this.notification});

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
          "Détails de l'alerte",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.deviceName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${notification.date}  •  ${notification.time}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _detailCard([
              _detailRow(
                'Turbidité',
                '${notification.turbidity.toStringAsFixed(2)} NTU',
              ),
              _detailRow(
                'Tension',
                '${notification.voltage.toStringAsFixed(2)} V',
              ),
              _detailRow('Statut', notification.status),
              _detailRow('ID appareil', notification.deviceId),
              if (notification.rawData['ip_address'] != null)
                _detailRow(
                  'Adresse IP',
                  notification.rawData['ip_address'].toString(),
                ),
              if (notification.rawData['wifi_rssi'] != null)
                _detailRow(
                  'Signal WiFi',
                  '${notification.rawData['wifi_rssi']} dBm',
                ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _detailCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: children),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class NotificationData {
  final String id; // clé Firebase
  final String deviceId;
  final String deviceName;
  final double turbidity;
  final double voltage;
  final String status;
  final DateTime dateTime;
  final Map<dynamic, dynamic> rawData; // toutes les données mesures

  NotificationData({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.turbidity,
    required this.voltage,
    required this.status,
    required this.dateTime,
    required this.rawData,
  });

  String get date =>
      '${dateTime.day.toString().padLeft(2, '0')}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.year}';

  String get time =>
      '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}';

  factory NotificationData.fromMap(String id, Map<dynamic, dynamic> map) {
    return NotificationData(
      id: id,
      deviceId: map['device_id']?.toString() ?? 'Inconnu',
      deviceName: map['device_name']?.toString() ?? 'Appareil inconnu',
      turbidity: (map['turbidity'] ?? 0).toDouble(),
      voltage: (map['voltage'] ?? 0).toDouble(),
      status: map['status']?.toString() ?? '',
      dateTime:
          DateTime.tryParse(map['datetime_iso']?.toString() ?? '') ??
          DateTime.now(),
      rawData: Map<dynamic, dynamic>.from(map),
    );
  }
}
