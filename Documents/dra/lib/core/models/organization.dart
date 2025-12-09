class Organization {
  final String id;
  final String name;
  final String? type; // 'orphanage', 'special_needs', 'children_home', 'rehabilitation_center'
  final String? district;
  final String? region; // 'Central', 'Eastern', 'Northern', 'Western'
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? contactPerson;
  final String? contactPhone;
  final String? contactEmail;
  final String? description;
  final int? capacity;
  final bool isVerified;
  final DateTime createdAt;
  final DateTime updatedAt;

  Organization({
    required this.id,
    required this.name,
    this.type,
    this.district,
    this.region,
    this.address,
    this.latitude,
    this.longitude,
    this.contactPerson,
    this.contactPhone,
    this.contactEmail,
    this.description,
    this.capacity,
    this.isVerified = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Organization.fromJson(Map<String, dynamic> json) {
    try {
      return Organization(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Unknown Organization',
        type: json['type']?.toString(),
        district: json['district']?.toString(),
        region: json['region']?.toString(),
        address: json['address']?.toString(),
        latitude: json['latitude'] != null ? (json['latitude'] as num).toDouble() : null,
        longitude: json['longitude'] != null ? (json['longitude'] as num).toDouble() : null,
        contactPerson: json['contact_person']?.toString(),
        contactPhone: json['contact_phone']?.toString(),
        contactEmail: json['contact_email']?.toString(),
        description: json['description']?.toString(),
        capacity: json['capacity'] != null ? (json['capacity'] as num).toInt() : null,
        isVerified: json['is_verified'] == true,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : DateTime.now(),
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : DateTime.now(),
      );
    } catch (e) {
      print('ERROR parsing organization JSON: $e');
      print('JSON data: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'district': district,
      'region': region,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'contact_person': contactPerson,
      'contact_phone': contactPhone,
      'contact_email': contactEmail,
      'description': description,
      'capacity': capacity,
      'is_verified': isVerified,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Organization copyWith({
    String? id,
    String? name,
    String? type,
    String? district,
    String? region,
    String? address,
    double? latitude,
    double? longitude,
    String? contactPerson,
    String? contactPhone,
    String? contactEmail,
    String? description,
    int? capacity,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Organization(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      district: district ?? this.district,
      region: region ?? this.region,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      contactPerson: contactPerson ?? this.contactPerson,
      contactPhone: contactPhone ?? this.contactPhone,
      contactEmail: contactEmail ?? this.contactEmail,
      description: description ?? this.description,
      capacity: capacity ?? this.capacity,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get typeDisplayName {
    if (type == null) return 'Organization';
    switch (type) {
      case 'orphanage':
        return 'Orphanage';
      case 'special_needs':
        return 'Special Needs Center';
      case 'children_home':
        return 'Children Home';
      case 'rehabilitation_center':
        return 'Rehabilitation Center';
      default:
        return type!;
    }
  }
  
  String get displayDistrict => district ?? 'Unknown District';
  String get displayAddress => address ?? 'No address provided';
}
