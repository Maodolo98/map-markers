class Place {
  final String id;
  final String title;
  final double latitude;
  final double longitude;

  Place({
    required this.id,
    required this.title,
    required this.latitude,
    required this.longitude,
  });

  // Pour convertir en Map pour le stockage local
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Pour créer un Place à partir d'un Map
  factory Place.fromMap(Map<String, dynamic> map) {
    return Place(
      id: map['id'],
      title: map['title'],
      latitude: map['latitude'],
      longitude: map['longitude'],
    );
  }
}