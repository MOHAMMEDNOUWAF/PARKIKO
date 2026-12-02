import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/firebase_service.dart';
import '../models/notification_record_model.dart';

/// Repository managing notification and WhatsApp delivery records in Firestore collection `notifications`.
class NotificationRepository {
  static final NotificationRepository instance = NotificationRepository._internal();
  NotificationRepository._internal();

  final List<NotificationRecordModel> _inMemoryNotifications = [];
  List<NotificationRecordModel> get inMemoryNotifications => List.unmodifiable(_inMemoryNotifications);

  Future<void> logNotification(NotificationRecordModel record) async {
    _inMemoryNotifications.add(record);

    if (FirebaseService.isInitialized) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseService.notificationsCollection)
            .doc(record.id)
            .set(record.toMap(), SetOptions(merge: true));
        debugPrint('[NotificationRepository] Notification ${record.id} logged to Firestore.');
      } catch (e) {
        debugPrint('[NotificationRepository] Offline / test notice: $e');
      }
    }
  }

  void clearInMemory() {
    _inMemoryNotifications.clear();
  }
}
