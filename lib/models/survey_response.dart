class SurveyResponse {
  const SurveyResponse({
    required this.id,
    this.ageGroup,
    required this.transportMode,
    required this.travelPurpose,
    required this.usualArea,
    required this.trafficFrequency,
    required this.trafficTimes,
    required this.travelImpact,
    required this.delayArea,
    required this.jamCause,
    required this.bestSolution,
    required this.publicTransportConvenience,
    required this.submittedAt,
  });

  final String id;
  final String? ageGroup;
  final String transportMode;
  final String travelPurpose;
  final String usualArea;
  final String trafficFrequency;
  final List<String> trafficTimes;
  final int travelImpact;
  final String delayArea;
  final String jamCause;
  final String bestSolution;
  final String publicTransportConvenience;
  final DateTime submittedAt;

  // Store answers in a simple JSON-friendly map on this device.
  Map<String, Object?> toJson() => {
        'id': id,
        'ageGroup': ageGroup,
        'transportMode': transportMode,
        'travelPurpose': travelPurpose,
        'usualArea': usualArea,
        'trafficFrequency': trafficFrequency,
        'trafficTimes': trafficTimes,
        'travelImpact': travelImpact,
        'delayArea': delayArea,
        'jamCause': jamCause,
        'bestSolution': bestSolution,
        'publicTransportConvenience': publicTransportConvenience,
        'submittedAt': submittedAt.toIso8601String(),
      };
}
