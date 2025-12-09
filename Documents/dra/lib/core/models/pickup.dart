import '../constants/enums.dart';
import 'donation.dart';

class Pickup {
  final String? id;
  final String donationId;
  final String? orgId;
  final String? assignedDriverId;
  final PickupStatus status;
  final String? pickupProof;
  final String? deliveryProof;
  final DateTime requestedAt;
  final DateTime updatedAt;
  final String? driverName;
  final String? recipientName;
  final String? notes;
  final Donation? donation;

  Pickup({
    this.id,
    required this.donationId,
    this.orgId,
    this.assignedDriverId,
    required this.status,
    this.pickupProof,
    this.deliveryProof,
    required this.requestedAt,
    required this.updatedAt,
    this.driverName,
    this.recipientName,
    this.notes,
    this.donation,
  });

  factory Pickup.fromJson(Map<String, dynamic> json) {
    return Pickup(
      id: json['id'] as String?,
      donationId: json['donation_id'] as String,
      orgId: json['org_id'] as String?,
      assignedDriverId: json['driver_id'] as String?,
      status: PickupStatus.fromString(json['status'] as String),
      pickupProof: json['pickup_photo_url'] as String?,
      deliveryProof: json['delivery_photo_url'] as String?,
      requestedAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      driverName: json['pickup_staff_name'] as String?,
      recipientName: json['delivery_staff_name'] as String?,
      notes: json['notes'] as String?,
      donation: json['donation'] != null ? Donation.fromJson(json['donation'] as Map<String, dynamic>) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'donation_id': donationId,
      if (orgId != null) 'org_id': orgId,
      if (assignedDriverId != null) 'driver_id': assignedDriverId,
      'status': status.value,
      if (pickupProof != null) 'pickup_photo_url': pickupProof,
      if (deliveryProof != null) 'delivery_photo_url': deliveryProof,
      'created_at': requestedAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      if (driverName != null) 'pickup_staff_name': driverName,
      if (recipientName != null) 'recipient_name': recipientName,
      if (notes != null) 'notes': notes,
    };
  }
}
