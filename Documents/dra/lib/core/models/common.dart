class LocationData {
  final double lat;
  final double lng;

  // Aliases for compatibility
  double get latitude => lat;
  double get longitude => lng;

  LocationData({
    required this.lat,
    required this.lng,
  });

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lat': lat,
      'lng': lng,
    };
  }
}

class PickupWindow {
  final DateTime from;
  final DateTime to;

  PickupWindow({
    required this.from,
    required this.to,
  });

  factory PickupWindow.fromJson(Map<String, dynamic> json) {
    return PickupWindow(
      from: DateTime.parse(json['from'] as String),
      to: DateTime.parse(json['to'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'from': from.toIso8601String(),
      'to': to.toIso8601String(),
    };
  }
}
