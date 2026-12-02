import 'package:cloud_firestore/cloud_firestore.dart';

/// Models a notification record stored in Firestore collection `notifications`.
class NotificationRecordModel {
  final String id;
  final String ticketId;
  final String ticketNumber;
  final String customerPhone;
  final String recipientName;
  final String channel; // 'SMS', 'WHATSAPP', 'IN_APP', 'PUSH'
  final String type; // 'INTAKE_CONFIRMATION', 'RETRIEVAL_READY', 'PAYMENT_RECEIPT'
  final String message;
  final String status; // 'QUEUED', 'SENT', 'DELIVERED', 'FAILED'
  final DateTime timestamp;

  const NotificationRecordModel({
    required this.id,
    required this.ticketId,
    required this.ticketNumber,
    required this.customerPhone,
    this.recipientName = '',
    this.channel = 'SMS',
    required this.type,
    required this.message,
    this.status = 'SENT',
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'ticketId': ticketId,
    'ticketNumber': ticketNumber,
    'customerPhone': customerPhone,
    'recipientName': recipientName,
    'channel': channel,
    'type': type,
    'message': message,
    'status': status,
    'timestamp': Timestamp.fromDate(timestamp),
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory NotificationRecordModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    return NotificationRecordModel(
      id: docId ?? map['id']?.toString() ?? '',
      ticketId: map['ticketId']?.toString() ?? '',
      ticketNumber: map['ticketNumber']?.toString() ?? '',
      customerPhone: map['customerPhone']?.toString() ?? '',
      recipientName: map['recipientName']?.toString() ?? '',
      channel: map['channel']?.toString() ?? 'SMS',
      type: map['type']?.toString() ?? 'ALERT',
      message: map['message']?.toString() ?? '',
      status: map['status']?.toString() ?? 'SENT',
      timestamp: parseDate(map['timestamp'] ?? map['createdAt']),
    );
  }
}
