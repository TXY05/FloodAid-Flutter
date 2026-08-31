class FloodStatus {
  final String stationId;
  final String state;
  final String status;
  final double? waterLevel;
  final String stationName;
  final String district;
  final String updatedAt;

  FloodStatus({
    required this.stationId,
    required this.state,
    required this.status,
    this.waterLevel,
    required this.stationName,
    required this.district,
    required this.updatedAt,
  });

  factory FloodStatus.fromFirestore(Map<String, dynamic> data) {
    return FloodStatus(
      stationId: data['stationId'] ?? '',
      state: data['stateName'] ?? '',
      status: (data['status'] ?? 'Unknown').toString().toLowerCase(),
      waterLevel: data['waterLevel'] != null
          ? (data['waterLevel'] as num).toDouble()
          : null,
      stationName: data['stationName'] ?? '',
      district: data['district'] ?? '',
      updatedAt: data['updatedAt'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stationId': stationId,
      'state': state,
      'status': status,
      'waterLevel': waterLevel,
      'stationName': stationName,
      'district': district,
      'updatedAt': updatedAt,
    };
  }
}
