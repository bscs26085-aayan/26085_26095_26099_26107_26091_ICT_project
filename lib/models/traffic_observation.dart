class TrafficObservation {
  const TrafficObservation({
    required this.id,
    required this.roadName,
    this.vehiclesIn15Minutes,
    this.direction,
    this.lanesCounted,
    required this.highestSpeed,
    required this.lowestSpeed,
    required this.averageSpeed,
    required this.freeFlowSpeed,
    required this.observedAt,
  });

  final String id;
  final String roadName;
  final int? vehiclesIn15Minutes;
  final String? direction;
  final int? lanesCounted;
  final double highestSpeed;
  final double lowestSpeed;
  final double averageSpeed;
  final double freeFlowSpeed;
  final DateTime observedAt;

  // Keep saved observations in a plain format that is easy to read as JSON.
  Map<String, Object?> toJson() => {
        'id': id,
        'roadName': roadName,
        'vehiclesIn15Minutes': vehiclesIn15Minutes,
        'direction': direction,
        'lanesCounted': lanesCounted,
        'highestSpeed': highestSpeed,
        'lowestSpeed': lowestSpeed,
        'averageSpeed': averageSpeed,
        'freeFlowSpeed': freeFlowSpeed,
        'observedAt': observedAt.toIso8601String(),
      };
}
