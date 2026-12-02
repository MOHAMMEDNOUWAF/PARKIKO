import 'package:cloud_firestore/cloud_firestore.dart';

enum ValetAssignmentTask {
  park,
  retrieval,
  handover;

  String get value {
    switch (this) {
      case ValetAssignmentTask.park:
        return 'PARK';
      case ValetAssignmentTask.retrieval:
        return 'RETRIEVAL';
      case ValetAssignmentTask.handover:
        return 'HANDOVER';
    }
  }

  static ValetAssignmentTask fromString(String? raw) {
    if (raw == null) return ValetAssignmentTask.park;
    final normalized = raw.trim().toUpperCase();
    if (normalized == 'RETRIEVAL' || normalized == 'RETRIEVE') return ValetAssignmentTask.retrieval;
    if (normalized == 'HANDOVER') return ValetAssignmentTask.handover;
    return ValetAssignmentTask.park;
  }
}

/// Represents a valet task assignment record stored in `valet_assignments/{id}`.
class ValetAssignmentModel {
  final String id;
  final String ticketId;
  final String ticketNumber;
  final String valetId;
  final String valetName;
  final String organizationId;
  final String locationId;
  final ValetAssignmentTask taskType;
  final String status; // 'ASSIGNED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED'
  final DateTime assignedAt;
  final DateTime? completedAt;

  const ValetAssignmentModel({
    required this.id,
    required this.ticketId,
    required this.ticketNumber,
    required this.valetId,
    required this.valetName,
    this.organizationId = 'default_org',
    required this.locationId,
    this.taskType = ValetAssignmentTask.park,
    this.status = 'ASSIGNED',
    required this.assignedAt,
    this.completedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'ticketId': ticketId,
    'ticketNumber': ticketNumber,
    'valetId': valetId,
    'valetName': valetName,
    'organizationId': organizationId,
    'locationId': locationId,
    'taskType': taskType.value,
    'status': status,
    'assignedAt': Timestamp.fromDate(assignedAt),
    'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory ValetAssignmentModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return ValetAssignmentModel(
      id: docId ?? map['id']?.toString() ?? '',
      ticketId: map['ticketId']?.toString() ?? '',
      ticketNumber: map['ticketNumber']?.toString() ?? '',
      valetId: map['valetId']?.toString() ?? '',
      valetName: map['valetName']?.toString() ?? '',
      organizationId: map['organizationId']?.toString() ?? 'default_org',
      locationId: map['locationId']?.toString() ?? '',
      taskType: ValetAssignmentTask.fromString(map['taskType']?.toString()),
      status: map['status']?.toString() ?? 'ASSIGNED',
      assignedAt: parseDate(map['assignedAt'] ?? map['createdAt']),
      completedAt: parseNullableDate(map['completedAt']),
    );
  }
}
