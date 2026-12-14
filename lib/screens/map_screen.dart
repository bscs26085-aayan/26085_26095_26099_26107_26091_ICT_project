// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/local_data_store.dart';

// Display saved GPS reports as points on an OpenStreetMap map.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _fallback = LatLng(37.422, -122.084);
  bool _loading = true;
  List<Map<String, dynamic>> _reports = [];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final reports = await LocalDataStore.loadJamReports();
      if (mounted) setState(() => _reports = reports);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final withLocation = _reports
        .where(
            (report) => report['latitude'] is num && report['longitude'] is num)
        .toList();
    final points = withLocation
        .map((report) => LatLng(
              (report['latitude'] as num).toDouble(),
              (report['longitude'] as num).toDouble(),
            ))
        .toList();
    final center = points.isEmpty ? _fallback : points.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Jam hotspot map')),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              options: MapOptions(initialCenter: center, initialZoom: 12),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.traffic_jams',
                ),
                if (points.isNotEmpty)
                  MarkerLayer(
                    markers: withLocation.map((report) {
                      final severity =
                          (report['severity'] as num?)?.toInt() ?? 5;
                      final color = severity >= 8
                          ? const Color(0xFFC6473D)
                          : severity >= 5
                              ? const Color(0xFFE49A37)
                              : const Color(0xFF176B5B);
                      return Marker(
                        point: LatLng(
                          (report['latitude'] as num).toDouble(),
                          (report['longitude'] as num).toDouble(),
                        ),
                        width: 48,
                        height: 52,
                        child: Tooltip(
                          message:
                              '${report['roadName'] ?? 'Road'} · ${report['cause'] ?? 'Jam'} · severity $severity/10',
                          child:
                              Icon(Icons.location_on, color: color, size: 42),
                        ),
                      );
                    }).toList(),
                  ),
                ExpandableAttributionLayer(
                  expandedBuilder: (_) => const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('© OpenStreetMap contributors'),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            color: Colors.white,
            child: _loading
                ? const LinearProgressIndicator()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_reports.length} saved jam reports',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  )),
                      const SizedBox(height: 4),
                      Text(
                        points.isEmpty
                            ? 'Reports with GPS locations will appear as map pins.'
                            : '${points.length} reports include a GPS location.',
                        style: const TextStyle(color: Color(0xFF66736F)),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
