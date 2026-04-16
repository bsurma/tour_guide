class TourStop {
  final String name;
  final double latitude;
  final double longitude;
  final String description;

  TourStop({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.description,
  });

  factory TourStop.fromJson(Map<String, dynamic> json) {
    return TourStop(
      name: json['name'] ?? '',
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      description: json['description'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'description': description,
    };
  }
}
