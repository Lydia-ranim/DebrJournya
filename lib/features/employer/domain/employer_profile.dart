import 'package:flutter/foundation.dart';

/// An employer's business profile (C1). [activity] is a `Catalog.activities`
/// key; [verified] is set by the team (C2 comes later).
@immutable
class EmployerProfile {
  const EmployerProfile({
    required this.name,
    required this.activity,
    required this.communeId,
    required this.address,
    required this.phone,
    this.description = '',
    this.verified = false,
  });

  final String name;
  final String activity;
  final int communeId;
  final String address;

  /// +213XXXXXXXXX — shown to a student only once accepted.
  final String phone;
  final String description;
  final bool verified;

  EmployerProfile copyWith({
    String? name,
    String? activity,
    int? communeId,
    String? address,
    String? phone,
    String? description,
    bool? verified,
  }) => EmployerProfile(
    name: name ?? this.name,
    activity: activity ?? this.activity,
    communeId: communeId ?? this.communeId,
    address: address ?? this.address,
    phone: phone ?? this.phone,
    description: description ?? this.description,
    verified: verified ?? this.verified,
  );

  /// Columns users may write in `employer_profiles`.
  Map<String, dynamic> toRow() => {
    'name': name.trim(),
    'activity': activity,
    'commune_id': communeId,
    'address': address.trim(),
    'description': description.trim(),
  };

  factory EmployerProfile.fromRow(Map<String, dynamic> r, {String? phone}) =>
      EmployerProfile(
        name: r['name'] as String,
        activity: r['activity'] as String,
        communeId: r['commune_id'] as int,
        address: r['address'] as String,
        phone: phone ?? (r['phone'] as String? ?? ''),
        description: r['description'] as String? ?? '',
        verified: r['verified'] as bool? ?? false,
      );
}
