// The current Flutter SDK still provides the Material widgets here.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'screens/report_jam_screen.dart';
import 'screens/route_planner_screen.dart';
import 'screens/map_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/traffic_observation_screen.dart';
import 'screens/survey_screen.dart';
import 'services/local_data_store.dart';

void main() {
  runApp(const TrafficJamsApp());
}

class TrafficJamsApp extends StatelessWidget {
  const TrafficJamsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gridlock',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B5B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _jamReportCount = 0;
  int _hotspotCount = 0;

  @override
  void initState() {
    super.initState();
    _loadJamReportCount();
  }

  // Refresh the snapshot from saved reports when Home opens or a page closes.
  Future<void> _loadJamReportCount() async {
    final reports = await LocalDataStore.loadJamReports();
    final mappedReports = reports.where((report) =>
        report['latitude'] is num && report['longitude'] is num).length;
    if (mounted) {
      setState(() {
        _jamReportCount = reports.length;
        _hotspotCount = mappedReports;
      });
    }
  }

  Future<void> _openComingSoon(BuildContext context, String screenName) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => screenName == 'Report a jam'
            ? const ReportJamScreen()
            : screenName == 'Route planner'
                ? const RoutePlannerScreen()
                : screenName == 'Traffic observation'
                    ? const TrafficObservationScreen()
                    : screenName == 'Survey'
                        ? const SurveyScreen()
                        : screenName == 'Map'
                            ? const MapScreen()
                            : screenName == 'Dashboard'
                                ? const DashboardScreen()
                                : ComingSoonScreen(screenName: screenName),
      ),
    );
    await _loadJamReportCount();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                // Wordmark gives the Home screen a clear identity.
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/brand/gridlock_logo.jpeg',
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gridlock',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'TRAFFIC, TOGETHER',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.1,
                            color: Color(0xFF66736F),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.people_alt_outlined, size: 15),
                          SizedBox(width: 5),
                          Text(
                            'COMMUNITY',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  'Know before\nyou go.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.08,
                        letterSpacing: -0.7,
                        color: const Color(0xFF18332D),
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'A clearer picture of the roads starts with local updates.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF66736F),
                        height: 1.4,
                      ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF176B5B), Color(0xFF0D5147)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x24176B5B),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Center(
                            child: Icon(
                              Icons.alt_route,
                              color: Color(0x227FFFF0),
                              size: 150,
                            ),
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x2EFFFFFF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'MAKE A DIFFERENCE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                letterSpacing: 1,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Help your city\nkeep moving.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1.08,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Share what you see on the road.',
                            style: TextStyle(
                              color: Color(0xFFE1F1EC),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () =>
                                  _openComingSoon(context, 'Report a jam'),
                              icon: const Icon(Icons.add_road, size: 18),
                              label: const Text('Report a jam'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF135B4E),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () =>
                                  _openComingSoon(context, 'Route planner'),
                              icon: const Icon(Icons.alt_route, size: 18),
                              label: const Text('Find a route'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFE0F0EA),
                                foregroundColor: const Color(0xFF135B4E),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                Text(
                  'Your traffic snapshot',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SnapshotCard(
                        icon: Icons.campaign_outlined,
                        label: 'Jams reported',
                        value: '$_jamReportCount',
                        hint: _jamReportCount == 1
                            ? '1 report saved'
                            : 'Reports saved on this device',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SnapshotCard(
                        icon: Icons.location_on_outlined,
                        label: 'Hotspots',
                        value: '$_hotspotCount',
                        hint: _hotspotCount == 0
                            ? 'No reports with GPS yet'
                            : _hotspotCount == 1
                                ? '1 report with GPS location'
                                : '$_hotspotCount reports with GPS locations',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Explore Gridlock',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                    ),
                    Text(
                      'MORE TOOLS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF75817D),
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.speed_outlined,
                        title: 'Observe traffic',
                        subtitle: 'Add road details',
                        color: const Color(0xFFE2F1EC),
                        onTap: () =>
                            _openComingSoon(context, 'Traffic observation'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.poll_outlined,
                        title: 'Take a survey',
                        subtitle: 'Share your commute',
                        color: const Color(0xFFE8E9F8),
                        onTap: () => _openComingSoon(context, 'Survey'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.map_outlined,
                        title: 'Hotspot map',
                        subtitle: 'See busy areas',
                        color: const Color(0xFFFFEEDC),
                        onTap: () => _openComingSoon(context, 'Map'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.insights_outlined,
                        title: 'Dashboard',
                        subtitle: 'Review patterns',
                        color: const Color(0xFFE4EFF8),
                        onTap: () => _openComingSoon(context, 'Dashboard'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: const Color(0xFF176B5B)),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF5E6D67),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: const TextStyle(fontSize: 10, color: Color(0xFF87918D)),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8EEEB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: const Color(0xFF254B42)),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF75817D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// A temporary destination confirms that each Home button opens a screen.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({required this.screenName, super.key});

  final String screenName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(screenName)),
      body: Center(
        child: Text('$screenName screen will be added next.'),
      ),
    );
  }
}
