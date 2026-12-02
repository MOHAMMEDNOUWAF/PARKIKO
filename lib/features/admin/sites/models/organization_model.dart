import 'package:cloud_firestore/cloud_firestore.dart';

/// Valet service organization entity representing enterprise tenants.
class OrganizationModel {
  final String id;
  final String name;
  final String code;
  final String status; // 'active', 'suspended'
  final String? contactEmail;
  final String? contactPhone;
  final List<String> locationIds;
  final DateTime createdAt;

  const OrganizationModel({
    required this.id,
    required this.name,
    this.code = 'PARKIKO',
    this.status = 'active',
    this.contactEmail,
    this.contactPhone,
    this.locationIds = const [],
    required this.createdAt,
  });

  bool get isActive => status.toLowerCase() == 'active';

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'code': code,
    'status': status,
    'contactEmail': contactEmail ?? '',
    'contactPhone': contactPhone ?? '',
    'locationIds': locationIds,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  factory OrganizationModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return DateTime.now();
    }

    final rawLocs = map['locationIds'];
    List<String> locs = [];
    if (rawLocs is List) {
      locs = rawLocs.map((e) => e.toString()).toList();
    }

    return OrganizationModel(
      id: docId ?? map['id']?.toString() ?? 'default_org',
      name: map['name']?.toString() ?? 'Parkiko Enterprise Valet',
      code: map['code']?.toString() ?? 'PARKIKO',
      status: map['status']?.toString() ?? 'active',
      contactEmail: map['contactEmail'] as String?,
      contactPhone: map['contactPhone'] as String?,
      locationIds: locs,
      createdAt: parseDate(map['createdAt']),
    );
  }

  OrganizationModel copyWith({
    String? id,
    String? name,
    String? code,
    String? status,
    String? contactEmail,
    String? contactPhone,
    List<String>? locationIds,
    DateTime? createdAt,
  }) {
    return OrganizationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      status: status ?? this.status,
      contactEmail: contactEmail ?? this.contactEmail,
      contactPhone: contactPhone ?? this.contactPhone,
      locationIds: locationIds ?? this.locationIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
