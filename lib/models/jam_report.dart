class JamReport {
  const JamReport({
    required this.id,
    required this.roadName,
    required this.cause,
    required this.severity,
    required this.reportedAt,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String roadName;
  final String cause;
  final int severity;
  final DateTime reportedAt;
  final double? latitude;
  final double? longitude;

  // Convert to a simple format that can be saved as JSON on the device.
  Map<String, Object?> toJson() => {
        'id': id,
        'roadName': roadName,
        'cause': cause,
        'severity': severity,
        'reportedAt': reportedAt.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
      };
}
