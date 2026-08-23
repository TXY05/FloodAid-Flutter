class Shelter {
  final String address;
  final String descriptions;
  final String name;
  final int id;
  final double latitude;
  final double longitude;

  Shelter({
    required this.address,
    required this.descriptions,
    required this.name,
    required this.id,
    required this.latitude,
    required this.longitude,
  });

  factory Shelter.fromMap(Map<String, dynamic> data) {

    return Shelter(
      address: data['address'] ?? '',
      descriptions: data['descriptions'] ?? '',
      name: data['name'] ?? '',
      id: data['id'] ?? 0,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'address': address,
      'descriptions': descriptions,
      'name': name,
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
