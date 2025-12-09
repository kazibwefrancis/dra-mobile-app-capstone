enum UserRole {
  donorIndividual('donor_individual'),
  donorCompany('donor_company'),
  receiver('receiver'),
  volunteer('volunteer'),
  admin('admin');

  final String value;
  const UserRole(this.value);

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.donorIndividual,
    );
  }

  String get displayName {
    switch (this) {
      case UserRole.donorIndividual:
        return 'Individual Donor';
      case UserRole.donorCompany:
        return 'Company Donor';
      case UserRole.receiver:
        return 'Charity Organization';
      case UserRole.volunteer:
        return 'Volunteer';
      case UserRole.admin:
        return 'Administrator';
    }
  }
}

enum DonationStatus {
  available('available'),
  requested('requested'),
  inTransit('in_transit'),
  reserved('reserved'),
  cancelled('cancelled'),
  completed('completed'),
  expired('expired');

  final String value;
  const DonationStatus(this.value);

  String get displayName {
    switch (this) {
      case DonationStatus.available:
        return 'Available';
      case DonationStatus.requested:
        return 'Requested';
      case DonationStatus.inTransit:
        return 'In Transit';
      case DonationStatus.reserved:
        return 'Reserved';
      case DonationStatus.cancelled:
        return 'Cancelled';
      case DonationStatus.completed:
        return 'Completed';
      case DonationStatus.expired:
        return 'Expired';
    }
  }

  static DonationStatus fromString(String value) {
    return DonationStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => DonationStatus.available,
    );
  }
}

enum PickupStatus {
  pending('pending'),
  assigned('assigned'),
  inProgress('in_progress'),
  picked('picked'),
  delivered('delivered'),
  cancelled('cancelled');

  final String value;
  const PickupStatus(this.value);

  static PickupStatus fromString(String value) {
    return PickupStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => PickupStatus.pending,
    );
  }
}

enum StorageCondition {
  roomTemp('room_temp'),
  refrigerated('refrigerated'),
  frozen('frozen'),
  hot('hot');

  final String value;
  const StorageCondition(this.value);
}

enum NotificationType {
  donationCreated('donation.created'),
  pickupAssigned('pickup.assigned'),
  pickupLocation('pickup.location'),
  pickupStatus('pickup.status'),
  organizationVerified('organization.verified'),
  messageSystem('message.system');

  final String value;
  const NotificationType(this.value);

  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => NotificationType.messageSystem,
    );
  }
}
