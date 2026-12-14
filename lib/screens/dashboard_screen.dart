// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../services/local_data_store.dart';

// Summarize the shared jam reports, observations, and survey answers.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _observations = [];
  List<Map<String, dynamic>> _surveys = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        LocalDataStore.loadJamReports(),
        LocalDataStore.loadTrafficObservations(),
        LocalDataStore.loadSurveyResponses(),
      ]);
      if (!mounted) return;
      setState(() {
        _reports = results[0];
        _observations = results[1];
        _surveys = results[2];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, int> _countBy(String key) {
    final counts = <String, int>{};
    for (final report in _reports) {
      final value = '${report[key] ?? 'Unknown'}';
      counts[value] = (counts[value] ?? 0) + 1;
    }
    return counts;
  }

  String _fixFor(String cause) {
    final value = cause.toLowerCase();
    if (value.contains('parking') ||
        value.contains('one-way') ||
        value.contains('one way')) {
      return 'Enforcement';
    }
    if (value.contains('junction')) return 'Improve traffic-light timing';
    if (value.contains('peak') || value.contains('rush')) {
      return 'Traffic warden during peak hours';
    }
    if (value.contains('accident')) return 'Faster incident response';
    if (value.contains('road work') || value.contains('construction')) {
      return 'Coordinate work hours and provide detours';
    }
    return 'Gather more observations before choosing a fix';
  }

  String _timeLabel(int hour) {
    final suffix = hour < 12 ? 'AM' : 'PM';
    final display = hour % 12 == 0 ? 12 : hour % 12;
    return '$display $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final roads = _countBy('roadName').entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final causes = _countBy('cause').entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final hours = <int, int>{};
    for (final report in _reports) {
      final date = DateTime.tryParse('${report['reportedAt']}');
      if (date != null) hours[date.hour] = (hours[date.hour] ?? 0) + 1;
    }
    final peakHours = hours.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final impacts =
        _surveys.map((item) => item['travelImpact']).whereType<num>().toList();
    final averageImpact = impacts.isEmpty
        ? null
        : impacts.map((value) => value.toDouble()).reduce((a, b) => a + b) /
            impacts.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Traffic dashboard'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh))
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: _metric('Jam reports', '${_reports.length}',
                              Icons.campaign_outlined)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _metric('Observations',
                              '${_observations.length}', Icons.speed_outlined)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _metric('Survey answers', '${_surveys.length}',
                              Icons.poll_outlined)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _sectionTitle('Worst roads'),
                  if (roads.isEmpty)
                    _empty(
                        'No jam reports yet. Add a report to see road patterns.')
                  else
                    ...roads.take(5).map((road) => _dataTile(
                          Icons.route_outlined,
                          road.key,
                          '${road.value} report${road.value == 1 ? '' : 's'}',
                        )),
                  const SizedBox(height: 18),
                  _sectionTitle('Peak hours'),
                  if (peakHours.isEmpty)
                    _empty('Reported times will be summarized here.')
                  else
                    ...peakHours.take(3).map((entry) => _dataTile(
                          Icons.schedule,
                          _timeLabel(entry.key),
                          '${entry.value} report${entry.value == 1 ? '' : 's'}',
                        )),
                  const SizedBox(height: 18),
                  _sectionTitle('Main causes'),
                  if (causes.isEmpty)
                    _empty(
                        'Causes will appear after jam reports are submitted.')
                  else
                    ...causes.take(5).map((entry) => _dataTile(
                          Icons.warning_amber_outlined,
                          entry.key,
                          '${entry.value} report${entry.value == 1 ? '' : 's'}',
                        )),
                  const SizedBox(height: 18),
                  _sectionTitle('Average travel impact'),
                  _dataTile(
                    Icons.sentiment_dissatisfied_outlined,
                    averageImpact == null
                        ? 'Not enough survey answers yet'
                        : '${averageImpact.toStringAsFixed(1)} / 10',
                    '${impacts.length} survey answer${impacts.length == 1 ? '' : 's'}',
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle('Suggested fixes'),
                  if (causes.isEmpty)
                    _empty(
                        'Fixes will be suggested when traffic causes are reported.')
                  else
                    ...causes.take(5).map((entry) => _dataTile(
                          Icons.lightbulb_outline,
                          entry.key,
                          _fixFor(entry.key),
                        )),
                  const SizedBox(height: 12),
                  const Text(
                    'Suggestions use the reported cause. Road widening or flyovers are not suggested from this limited data.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF66736F)),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _metric(String label, String value, IconData icon) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6ECE8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF176B5B), size: 19),
            const SizedBox(height: 9),
            Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF66736F), fontSize: 10)),
          ],
        ),
      );

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );

  Widget _dataTile(IconData icon, String title, String subtitle) => Card(
        margin: const EdgeInsets.only(bottom: 7),
        color: Colors.white,
        child: ListTile(
          dense: true,
          leading: Icon(icon, color: const Color(0xFF176B5B)),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
        ),
      );

  Widget _empty(String message) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
        child: Text(message, style: const TextStyle(color: Color(0xFF66736F))),
      );
}
