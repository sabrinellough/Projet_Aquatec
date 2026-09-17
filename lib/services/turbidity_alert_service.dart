import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';

class TurbidityAlertService {
  static final DatabaseReference _devicesRef = FirebaseDatabase.instance.ref(
    'devices',
  );
  static final DatabaseReference _notificationsRef = FirebaseDatabase.instance
      .ref('notifications');

  /// Seuil en dessous duquel une alerte est déclenchée (NTU)
  static const double alertThreshold = 1000.0;

  static bool _isListening = false;

  static void startListening() {
    if (_isListening) return; // on evite le double listen
    _isListening = true;

    debugPrint(
      'TurbidityAlertService : écoute démarrée (seuil = $alertThreshold NTU)',
    );

    _devicesRef.onValue.listen(
      (event) async {
        final data = event.snapshot.value;
        if (data == null || data is! Map) return;

        final devices = Map<dynamic, dynamic>.from(data);

        for (final entry in devices.entries) {
          final deviceId = entry.key.toString();
          final deviceData = Map<dynamic, dynamic>.from(entry.value as Map);

          final turbidity = (deviceData['turbidity'] ?? 0).toDouble();
          final time = deviceData['time']?.toString() ?? '';

          debugPrint(
            '$deviceId -> turbidity=$turbidity (seuil=$alertThreshold)',
          );

          if (turbidity < alertThreshold && time.isNotEmpty) {
            await _tryCreateAlert(deviceId, deviceData, time);
          }
        }
      },
      onError: (e) {
        debugPrint('TurbidityAlertService : erreur d\'écoute -> $e');
      },
    );
  }

  static Future<void> _tryCreateAlert(
    String deviceId,
    Map<dynamic, dynamic> deviceData,
    String time,
  ) async {
    try {
      final existing = await _notificationsRef
          .orderByChild('device_id')
          .equalTo(deviceId)
          .get();

      if (existing.exists && existing.value != null) {
        final children = Map<dynamic, dynamic>.from(existing.value as Map);
        final alreadyExists = children.values.any(
          (v) => (v as Map)['time'] == time,
        );
        if (alreadyExists) {
          debugPrint('Alerte déjà existante pour $deviceId à $time, ignorée.');
          return;
        }
      }

      final newAlert = {
        ...deviceData,
        'datetime_iso': DateTime.now().toIso8601String(),
      };

      await _notificationsRef.push().set(newAlert);
      debugPrint(
        'Alerte créée pour $deviceId (turbidity=${deviceData['turbidity']})',
      );
    } catch (e) {
      debugPrint('Erreur lors de la création de l\'alerte pour $deviceId : $e');
    }
  }

  static void stopListening() {
    _devicesRef.onValue.drain();
    _isListening = false;
  }
}
