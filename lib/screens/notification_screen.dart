import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../widgets/bottom_nav_bars.dart';
import '../widgets/notification_item.dart';
import '../models/notification_data.dart';
import 'notification_detail_screen.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final DatabaseReference _notificationsRef = FirebaseDatabase.instance.ref(
    'notifications',
  );

  void _deleteNotification(String id) {
    _notificationsRef.child(id).remove();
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
          'Notification',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: _notificationsRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final value = snapshot.data?.snapshot.value;
          if (value == null) {
            return const Center(
              child: Text(
                'Aucune alerte de turbidité pour le moment',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final map = Map<dynamic, dynamic>.from(value as Map);
          final notifications =
              map.entries
                  .map(
                    (e) => NotificationData.fromMap(
                      e.key.toString(),
                      Map<dynamic, dynamic>.from(e.value as Map),
                    ),
                  )
                  .toList()
                ..sort(
                  (a, b) => b.dateTime.compareTo(a.dateTime),
                ); // plus récent d'abord

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              return NotificationItem(
                notification: notif,
                onView: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          NotificationDetailScreen(notification: notif),
                    ),
                  );
                },
                onDelete: () => _deleteNotification(notif.id),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const BottomNavBars(currentIndex: 4),
    );
  }
}
