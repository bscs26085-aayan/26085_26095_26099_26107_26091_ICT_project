import 'dart:convert';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../services/local_data_store.dart';

// A route picker that compares OSM alternatives with recent reports on this phone.
class RoutePlannerScreen extends StatefulWidget {
  const RoutePlannerScreen({super.key});

  @override
  State<RoutePlannerScreen> createState() => _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends State<RoutePlannerScreen> {
  static const _fallbackCenter = LatLng(37.422, -122.084);
  final _mapController = MapController();

  LatLng? _start;
  LatLng? _destination;
  bool _choosingStart = false;
  bool _loadingLocation = false;
  bool _loadingRoutes = false;
  String? _message;
  List<_RouteOption> _routes = [];
  int _selectedRoute = 0;

  Future<void> _useCurrentLocation() async {
    setState(() {
      _loadingLocation = true;
      _message = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Turn on Location services and try again.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
            'Allow Gridlock to use your location, or tap the map to choose a start.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() {
        _start = point;
        _choosingStart = false;
        _routes = [];
      });
      _mapController.move(point, 14);
    } catch (error) {
      if (mounted) {
        setState(
            () => _message = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  void _onMapTap(TapPosition _, LatLng point) {
    setState(() {
      if (_choosingStart) {
        _start = point;
        _choosingStart = false;
      } else {
        _destination = point;
      }
      _routes = [];
      _message = null;
    });
  }

  Future<void> _findRoutes() async {
    final start = _start;
    final destination = _destination;
    if (start == null || destination == null) return;

    setState(() {
      _loadingRoutes = true;
      _message = null;
      _routes = [];
    });

    try {
      final coordinates =
          '${start.longitude},${start.latitude};${destination.longitude},${destination.latitude}';
      final uri = Uri.https(
        'router.project-osrm.org',
        '/route/v1/driving/$coordinates',
        {
          'alternatives': '2',
          'overview': 'full',
          'geometries': 'geojson',
        },
      );
      final response = await http.get(uri, headers: {
        'User-Agent': 'Gridlock-Student-App/1.0'
      }).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception(
            'The route service could not be reached. Try again later.');
      }

      final result = jsonDecode(response.body) as Map<String, dynamic>;
      if (result['code'] != 'Ok') {
        throw Exception('No drivable route was found between those points.');
      }

      final savedReports = await LocalDataStore.loadJamReports();
      final options = (result['routes'] as List<dynamic>).map((rawRoute) {
        final route = rawRoute as Map<String, dynamic>;
        final geometry = route['geometry'] as Map<String, dynamic>;
        final points = (geometry['coordinates'] as List<dynamic>)
            .map((pair) => pair as List<dynamic>)
            .map((pair) => LatLng(
                  (pair[1] as num).toDouble(),
                  (pair[0] as num).toDouble(),
                ))
            .toList();
        final nearbyReports = _reportsNearRoute(points, savedReports);
        return _RouteOption(
          points: points,
          distanceMeters: (route['distance'] as num).toDouble(),
          durationSeconds: (route['duration'] as num).toDouble(),
          reportCount: nearbyReports.$1,
          reportScore: nearbyReports.$2,
        );
      }).toList()
        ..sort((a, b) {
          final byReports = a.reportScore.compareTo(b.reportScore);
          return byReports != 0
              ? byReports
              : a.durationSeconds.compareTo(b.durationSeconds);
        });

      if (!mounted) return;
      setState(() {
        _routes = options;
        _selectedRoute = 0;
      });
      if (options.isNotEmpty && options.first.points.isNotEmpty) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(options.first.points),
            padding: const EdgeInsets.all(40),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
            () => _message = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loadingRoutes = false);
    }
  }

  // Recent reports near a route add a severity-weighted score; smaller is better.
  (int, double) _reportsNearRoute(
    List<LatLng> route,
    List<Map<String, dynamic>> reports,
  ) {
    final now = DateTime.now();
    var count = 0;
    var score = 0.0;
    for (final report in reports) {
      final latitude = (report['latitude'] as num?)?.toDouble();
      final longitude = (report['longitude'] as num?)?.toDouble();
      final time = DateTime.tryParse('${report['reportedAt']}');
      if (latitude == null || longitude == null || time == null) continue;
      final ageHours = now.difference(time).inMinutes / 60;
      if (ageHours < 0 || ageHours > 8) continue;

      final nearestDistance = _distanceToRouteMeters(
        LatLng(latitude, longitude),
        route,
      );
      if (nearestDistance <= 400) {
        count++;
        final severity = (report['severity'] as num?)?.toDouble() ?? 5;
        score += severity * (1 - ageHours / 8);
      }
    }
    return (count, score);
  }

  double _distanceToRouteMeters(LatLng point, List<LatLng> route) {
    if (route.isEmpty) return double.infinity;
    const metersPerDegree = 111320.0;
    final latitudeScale = math.cos(point.latitude * math.pi / 180);
    double x(double longitude) => longitude * metersPerDegree * latitudeScale;
    double y(double latitude) => latitude * metersPerDegree;

    var nearest = double.infinity;
    for (var index = 0; index < route.length; index++) {
      final first = route[index];
      if (index == route.length - 1) {
        nearest = math.min(
          nearest,
          math.sqrt(math.pow(x(first.longitude) - x(point.longitude), 2) +
              math.pow(y(first.latitude) - y(point.latitude), 2)),
        );
        continue;
      }
      final second = route[index + 1];
      final ax = x(first.longitude);
      final ay = y(first.latitude);
      final dx = x(second.longitude) - ax;
      final dy = y(second.latitude) - ay;
      final lengthSquared = dx * dx + dy * dy;
      final fraction = lengthSquared == 0
          ? 0.0
          : (((x(point.longitude) - ax) * dx + (y(point.latitude) - ay) * dy) /
                  lengthSquared)
              .clamp(0.0, 1.0);
      final closestX = ax + fraction * dx;
      final closestY = ay + fraction * dy;
      nearest = math.min(
        nearest,
        math.sqrt(math.pow(closestX - x(point.longitude), 2) +
            math.pow(closestY - y(point.latitude), 2)),
      );
    }
    return nearest;
  }

  String _formatDistance(double meters) => meters >= 1000
      ? '${(meters / 1000).toStringAsFixed(1)} km'
      : '${meters.round()} m';

  String _formatDuration(double seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes min estimate';
    return '${minutes ~/ 60} hr ${minutes % 60} min estimate';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final center = _start ?? _destination ?? _fallbackCenter;
    final routeLines = <Polyline>[];
    for (var i = 0; i < _routes.length; i++) {
      routeLines.add(
        Polyline(
          points: _routes[i].points,
          color: i == _selectedRoute ? colors.primary : const Color(0x885A7C9A),
          strokeWidth: i == _selectedRoute ? 6 : 4,
        ),
      );
    }
    final markers = <Marker>[];
    if (_start case final start?) {
      markers.add(_pin(start, const Color(0xFF176B5B), Icons.trip_origin));
    }
    if (_destination case final destination?) {
      markers.add(
        _pin(destination, const Color(0xFFD85B4B), Icons.location_on),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Find a route')),
      body: Column(
        children: [
          Expanded(
            flex: 6,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 13,
                    onTap: _onMapTap,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.traffic_jams',
                    ),
                    if (routeLines.isNotEmpty)
                      PolylineLayer(polylines: routeLines),
                    if (markers.isNotEmpty) MarkerLayer(markers: markers),
                    ExpandableAttributionLayer(
                      initialExpansionDuration: const Duration(seconds: 4),
                      expandedBuilder: (_) => const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('© OpenStreetMap contributors'),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _choosingStart
                          ? 'Tap map to choose starting point'
                          : 'Tap map to choose destination',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _choosingStart = true;
                          _message = null;
                        }),
                        icon: const Icon(Icons.trip_origin, size: 17),
                        label: const Text('Choose start on map'),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: _choosingStart
                                ? colors.primary
                                : const Color(0xFFD7E2DD),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _loadingLocation ? null : _useCurrentLocation,
                        icon: _loadingLocation
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location, size: 17),
                        label: const Text('Use my location'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Start: ${_start == null ? 'choose on map or use location' : _coordinateLabel(_start!)}',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF66736F)),
                ),
                Text(
                  'Destination: ${_destination == null ? 'tap the map to choose' : _coordinateLabel(_destination!)}',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF66736F)),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed:
                      _start != null && _destination != null && !_loadingRoutes
                          ? _findRoutes
                          : null,
                  icon: _loadingRoutes
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.alt_route),
                  label:
                      Text(_loadingRoutes ? 'Finding routes…' : 'Find routes'),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Map tiles come from OpenStreetMap. Route lookup sends your selected locations to OSRM. Times are estimates, and rankings use recent jam reports saved on this device.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF66736F)),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 10),
                  Text(_message!, style: const TextStyle(color: Colors.red)),
                ],
                if (_routes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Suggested routes',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  for (var index = 0; index < _routes.length; index++)
                    _routeCard(index, _routes[index], colors),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _coordinateLabel(LatLng point) =>
      '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';

  Marker _pin(LatLng point, Color color, IconData icon) => Marker(
        point: point,
        width: 42,
        height: 42,
        child: Icon(icon, color: color, size: 34),
      );

  Widget _routeCard(int index, _RouteOption route, ColorScheme colors) {
    final isSelected = index == _selectedRoute;
    final summary = route.reportCount == 0
        ? 'No recent reports nearby'
        : '${route.reportCount} recent report${route.reportCount == 1 ? '' : 's'} nearby';
    return Card(
      color: isSelected ? colors.secondaryContainer : Colors.white,
      child: ListTile(
        selected: isSelected,
        leading: CircleAvatar(
          backgroundColor:
              isSelected ? colors.primary : const Color(0xFFE8EFEC),
          foregroundColor: isSelected ? Colors.white : colors.primary,
          child: Text('${index + 1}'),
        ),
        title: Text(index == 0 ? 'Best report match' : 'Alternative route'),
        subtitle: Text(
          '${_formatDistance(route.distanceMeters)} · ${_formatDuration(route.durationSeconds)}\n$summary',
        ),
        isThreeLine: true,
        trailing:
            isSelected ? Icon(Icons.check_circle, color: colors.primary) : null,
        onTap: () {
          setState(() => _selectedRoute = index);
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(route.points),
              padding: const EdgeInsets.all(40),
            ),
          );
        },
      ),
    );
  }
}

class _RouteOption {
  const _RouteOption({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.reportCount,
    required this.reportScore,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final int reportCount;
  final double reportScore;
}
