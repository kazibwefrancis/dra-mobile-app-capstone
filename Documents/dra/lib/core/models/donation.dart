import '../constants/enums.dart';
import 'common.dart';
import 'user.dart';

class Donation {
  final String? id;
  final String clientId;
  final String title;
  final String description;
  final double quantityEstKg;
  final StorageCondition storageCondition;
  final PickupWindow pickupWindow;
  final String donorId;
  final String? receiverId;
  final String donorType;
  final List<String> photos;
  final LocationData location;
  final DonationStatus status;
  final DateTime createdAt;
  final String visibility;
  final String? donorName;
  final double? distance;
  final String? locationName;
  final User? donor;
  final User? receiver;
  final String? donorPhone;
  final String? pickupAddress;
  final String? destinationAddress;

  // New delivery tracking fields
  final String? destinationOrganizationId;
  final String? deliveryMethod; // 'boda', 'vehicle', 'self_delivery', 'courier'
  final String
  pickupStatus; // 'pending_pickup', 'picked_up', 'in_transit', 'delivered'
  final String? deliveryPersonName;
  final String? deliveryPersonPhone;
  final DateTime? pickupConfirmedAt;
  final DateTime? deliveryConfirmedAt;
  final String? receivedByName;
  final String? receivedByPhone;

  // Recipient thank you fields
  final String? receivedPhotoUrl;
  final String? receivedMessage;
  final int? totalMealsEst;

  // Aliases for backwards compatibility
  DateTime get pickupWindowFrom => pickupWindow.from;
  DateTime get pickupWindowTo => pickupWindow.to;
  String get donationType => donorType; // Map donationType to donorType
  String? get photoUrl =>
      photos.isNotEmpty ? photos.first : null; // Get first photo

  Donation({
    this.id,
    required this.clientId,
    required this.title,
    required this.description,
    required this.quantityEstKg,
    required this.storageCondition,
    required this.pickupWindow,
    required this.donorId,
    this.receiverId,
    required this.donorType,
    required this.photos,
    required this.location,
    required this.status,
    required this.createdAt,
    this.visibility = 'public',
    this.donorName,
    this.distance,
    this.locationName,
    this.donor,
    this.receiver,
    this.donorPhone,
    this.pickupAddress,
    this.destinationAddress,
    this.destinationOrganizationId,
    this.deliveryMethod,
    this.pickupStatus = 'pending_pickup',
    this.deliveryPersonName,
    this.deliveryPersonPhone,
    this.pickupConfirmedAt,
    this.deliveryConfirmedAt,
    this.receivedByName,
    this.receivedByPhone,
    this.receivedPhotoUrl,
    this.receivedMessage,
    this.totalMealsEst,
  });

  factory Donation.fromJson(Map<String, dynamic> json) {
    return Donation(
      id: json['id']?.toString(),
      clientId: json['client_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      description: json['description']?.toString() ?? '',
      quantityEstKg: (json['quantity_est_kg'] as num?)?.toDouble() ?? 0.0,
      storageCondition: StorageCondition.values.firstWhere(
        (e) => e.value == json['storage_condition'],
        orElse: () => StorageCondition.roomTemp,
      ),
      pickupWindow: PickupWindow(
        from: DateTime.parse(json['pickup_window_from'] as String),
        to: DateTime.parse(json['pickup_window_to'] as String),
      ),
      donorId: json['donor_id']?.toString() ?? '',
      receiverId: json['receiver_id']?.toString(),
      donorType: json['donor_type']?.toString() ?? 'individual',
      photos: json['photos'] != null
          ? List<String>.from(json['photos'] as List)
          : [],
      location: LocationData(
        lat: (json['latitude'] as num?)?.toDouble() ?? 0.0,
        lng: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      ),
      status: DonationStatus.fromString(
        json['status']?.toString() ?? 'available',
      ),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      visibility: json['visibility']?.toString() ?? 'public',
      donorName: json['donor_name']?.toString(),
      locationName: json['location_name']?.toString(),
      donor: json['donor'] != null
          ? User.fromJson(json['donor'] as Map<String, dynamic>)
          : null,
      receiver: json['receiver'] != null
          ? User.fromJson(json['receiver'] as Map<String, dynamic>)
          : null,
      distance: (json['distance'] as num?)?.toDouble(),
      donorPhone: json['donor_phone']?.toString(),
      pickupAddress: json['pickup_address']?.toString(),
      destinationAddress: json['destination_address']?.toString(),
      destinationOrganizationId: json['destination_organization_id'] as String?,
      deliveryMethod: json['delivery_method'] as String?,
      pickupStatus: json['pickup_status'] as String? ?? 'pending_pickup',
      deliveryPersonName: json['delivery_person_name'] as String?,
      deliveryPersonPhone: json['delivery_person_phone'] as String?,
      pickupConfirmedAt: json['pickup_confirmed_at'] != null
          ? DateTime.parse(json['pickup_confirmed_at'] as String)
          : null,
      deliveryConfirmedAt: json['delivery_confirmed_at'] != null
          ? DateTime.parse(json['delivery_confirmed_at'] as String)
          : null,
      receivedByName: json['received_by_name'] as String?,
      receivedByPhone: json['received_by_phone'] as String?,
      receivedPhotoUrl: json['received_photo_url'] as String?,
      receivedMessage: json['received_message'] as String?,
      totalMealsEst: json['total_meals_est'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'client_id': clientId,
      'title': title,
      'description': description,
      'quantity_est_kg': quantityEstKg,
      'storage_condition': storageCondition.value,
      'pickup_window': pickupWindow.toJson(),
      'donor_id': donorId,
      'donor_type': donorType,
      'photos': photos,
      'location': location.toJson(),
      'status': status.value,
      'created_at': createdAt.toIso8601String(),
      'visibility': visibility,
      if (donorName != null) 'donor_name': donorName,
      if (distance != null) 'distance': distance,
      if (destinationOrganizationId != null)
        'destination_organization_id': destinationOrganizationId,
      if (deliveryMethod != null) 'delivery_method': deliveryMethod,
      'pickup_status': pickupStatus,
      if (deliveryPersonName != null)
        'delivery_person_name': deliveryPersonName,
      if (deliveryPersonPhone != null)
        'delivery_person_phone': deliveryPersonPhone,
      if (pickupConfirmedAt != null)
        'pickup_confirmed_at': pickupConfirmedAt!.toIso8601String(),
      if (deliveryConfirmedAt != null)
        'delivery_confirmed_at': deliveryConfirmedAt!.toIso8601String(),
      if (receivedByName != null) 'received_by_name': receivedByName,
      if (receivedByPhone != null) 'received_by_phone': receivedByPhone,
    };
  }
}
