// The current Flutter SDK still provides the Material widgets here.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/jam_report.dart';
import '../services/local_data_store.dart';

class ReportJamScreen extends StatefulWidget {
  const ReportJamScreen({super.key});

  @override
  State<ReportJamScreen> createState() => _ReportJamScreenState();
}

class _ReportJamScreenState extends State<ReportJamScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roadController = TextEditingController();
  final _causes = const [
    'Wrong parking',
    'One-way violation',
    'Busy junction',
    'Peak-hour rush',
    'Road work',
    'Accident',
    'Other',
  ];

  String? _cause;
  int _severity = 5;
  DateTime _reportedAt = DateTime.now();
  Position? _position;
  bool _isLocating = true;
  bool _isSaving = false;
  bool _locationDeniedForever = false;
  String? _locationMessage;

  @override
  void initState() {
    super.initState();
    // Try to fill GPS as soon as the user opens this report form.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadLocation();
    });
  }

  @override
  void dispose() {
    _roadController.dispose();
    super.dispose();
  }

  Future<void> _loadLocation() async {
    setState(() {
      _isLocating = true;
      _locationMessage = null;
      _locationDeniedForever = false;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _locationMessage = 'Turn on Location on your device.');
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _locationDeniedForever = true;
            _locationMessage = 'Allow location access in app settings.';
          });
        }
        return;
      }

      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(
            () => _locationMessage = 'Location permission was not granted.',
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (mounted) setState(() => _position = position);
    } catch (_) {
      if (mounted) {
        setState(() {
          _locationMessage =
              'Could not get GPS right now. Try again in a moment.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _changeTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reportedAt),
    );
    if (selectedTime == null) return;

    setState(() {
      _reportedAt = DateTime(
        _reportedAt.year,
        _reportedAt.month,
        _reportedAt.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  Future<void> _saveReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cause == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose the main cause of the jam.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final report = JamReport(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        roadName: _roadController.text.trim(),
        cause: _cause!,
        severity: _severity,
        reportedAt: _reportedAt,
        latitude: _position?.latitude,
        longitude: _position?.longitude,
      );
      final sharedOnline = await LocalDataStore.saveJamReport(report);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(sharedOnline && LocalDataStore.usesSharedBackend
              ? 'Jam report saved to Gridlock.'
              : 'Saved on this device. Start the Gridlock server to share it.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this report. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String get _severityDescription {
    if (_severity <= 3) return 'Light congestion';
    if (_severity <= 7) return 'Moderate congestion';
    return 'Severe congestion';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final timeText = TimeOfDay.fromDateTime(_reportedAt).format(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Report a jam')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F2ED),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.campaign_outlined,
                        size: 30, color: Color(0xFF176B5B)),
                    SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Share what is happening',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Your report helps others plan their trip.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF5E6D67),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Jam details',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roadController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Road name',
                  hintText: 'For example, Main Street',
                  prefixIcon: Icon(Icons.route_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter the road name.'
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _cause,
                decoration: const InputDecoration(
                  labelText: 'Main cause',
                  prefixIcon: Icon(Icons.warning_amber_rounded),
                ),
                hint: const Text('Choose the cause'),
                items: _causes
                    .map((cause) => DropdownMenuItem(
                          value: cause,
                          child: Text(cause),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _cause = value),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Severity',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '$_severity / 10',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _severity.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_severity',
                onChanged: (value) => setState(() => _severity = value.round()),
              ),
              Text(
                _severityDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF66736F), fontSize: 12),
              ),
              const SizedBox(height: 22),
              Text('Time and location',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              _InfoCard(
                icon: Icons.schedule_outlined,
                title: 'Reported at',
                detail: '$timeText · filled automatically',
                trailing: TextButton(
                  onPressed: _changeTime,
                  child: const Text('Change'),
                ),
              ),
              const SizedBox(height: 10),
              _LocationCard(
                isLoading: _isLocating,
                position: _position,
                message: _locationMessage,
                deniedForever: _locationDeniedForever,
                onRetry: _loadLocation,
              ),
              const SizedBox(height: 26),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveReport,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Saving...' : 'Save jam report'),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                LocalDataStore.usesSharedBackend
                    ? 'Reports sync with the local Gridlock service when connected.'
                    : 'Reports are stored on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Color(0xFF7A8681)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 7, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EEEB)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF176B5B)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(detail,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF75817D))),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.isLoading,
    required this.position,
    required this.message,
    required this.deniedForever,
    required this.onRetry,
  });

  final bool isLoading;
  final Position? position;
  final String? message;
  final bool deniedForever;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final hasPosition = position != null;
    final coordinateText = hasPosition
        ? '${position!.latitude.toStringAsFixed(5)}, ${position!.longitude.toStringAsFixed(5)}'
        : (message ?? 'Getting your location...');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EEEB)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE2F1EC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              hasPosition ? Icons.location_on : Icons.my_location,
              color: const Color(0xFF176B5B),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GPS location',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  coordinateText,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF75817D),
                  ),
                ),
              ],
            ),
          ),
          if (isLoading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (!hasPosition)
            IconButton(
              tooltip: deniedForever ? 'Open app settings' : 'Try again',
              onPressed: () async {
                if (deniedForever) {
                  await Geolocator.openAppSettings();
                } else {
                  await onRetry();
                }
              },
              icon:
                  Icon(deniedForever ? Icons.settings_outlined : Icons.refresh),
            )
          else
            const Icon(Icons.check_circle, color: Color(0xFF176B5B)),
        ],
      ),
    );
  }
}
