// The current Flutter SDK still provides the Material widgets here.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/traffic_observation.dart';
import '../services/local_data_store.dart';

class TrafficObservationScreen extends StatefulWidget {
  const TrafficObservationScreen({super.key});

  @override
  State<TrafficObservationScreen> createState() =>
      _TrafficObservationScreenState();
}

class _TrafficObservationScreenState extends State<TrafficObservationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roadController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _lanesController = TextEditingController();
  final _directionController = TextEditingController();
  final _highestController = TextEditingController();
  final _lowestController = TextEditingController();
  final _averageController = TextEditingController();
  final _freeFlowController = TextEditingController();

  DateTime _observedAt = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _roadController.dispose();
    _vehicleController.dispose();
    _lanesController.dispose();
    _directionController.dispose();
    _highestController.dispose();
    _lowestController.dispose();
    _averageController.dispose();
    _freeFlowController.dispose();
    super.dispose();
  }

  double? _number(TextEditingController controller) =>
      double.tryParse(controller.text.trim());

  int? _wholeNumber(TextEditingController controller) =>
      int.tryParse(controller.text.trim());

  double? get _flowPerLane {
    final count = _wholeNumber(_vehicleController);
    final lanes = _wholeNumber(_lanesController);
    if (count == null || lanes == null || lanes <= 0) return null;
    // A 15-minute count is scaled to its hourly equivalent, then divided by lanes.
    return count * 4 / lanes;
  }

  double? get _estimatedDensity {
    final flow = _flowPerLane;
    final average = _number(_averageController);
    if (flow == null || average == null || average <= 0) return null;
    // Approximate density = traffic flow per lane / average speed.
    return flow / average;
  }

  String? get _congestion {
    final average = _number(_averageController);
    final freeFlow = _number(_freeFlowController);
    if (average == null || freeFlow == null || freeFlow <= 0 || average < 0) {
      return null;
    }
    final ratio = average / freeFlow;
    if (ratio < 0.40) return 'High';
    if (ratio <= 0.70) return 'Medium';
    return 'Low';
  }

  Future<void> _changeTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_observedAt),
    );
    if (selected == null) return;
    setState(() {
      _observedAt = DateTime(
        _observedAt.year,
        _observedAt.month,
        _observedAt.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  String? _requiredNumber(String? value,
      {required bool whole, bool allowZero = false}) {
    final parsed = whole
        ? int.tryParse(value?.trim() ?? '')
        : double.tryParse(value?.trim() ?? '');
    if (parsed == null) return 'Enter a valid number.';
    if (allowZero ? parsed < 0 : parsed <= 0) {
      return allowZero
          ? 'Enter zero or greater.'
          : 'Enter a number above zero.';
    }
    return null;
  }

  String? _validateSpeedOrder() {
    final high = _number(_highestController);
    final low = _number(_lowestController);
    final average = _number(_averageController);
    if (high != null && low != null && high < low) {
      return 'Highest speed must be at least the lowest speed.';
    }
    if (high != null && average != null && average > high) {
      return 'Average speed cannot exceed the highest speed.';
    }
    if (low != null && average != null && average < low) {
      return 'Average speed cannot be below the lowest speed.';
    }
    return null;
  }

  Future<void> _saveObservation() async {
    if (!_formKey.currentState!.validate()) return;
    final vehicleCount = _wholeNumber(_vehicleController);
    final lanesCounted = _wholeNumber(_lanesController);
    if (vehicleCount != null &&
        (lanesCounted == null || _directionController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Add the direction and number of lanes for this count.'),
        ),
      );
      return;
    }
    final speedError = _validateSpeedOrder();
    if (speedError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(speedError)),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final sharedOnline = await LocalDataStore.saveTrafficObservation(
        TrafficObservation(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          roadName: _roadController.text.trim(),
          vehiclesIn15Minutes: vehicleCount,
          direction: _directionController.text.trim().isEmpty
              ? null
              : _directionController.text.trim(),
          lanesCounted: lanesCounted,
          highestSpeed: _number(_highestController)!,
          lowestSpeed: _number(_lowestController)!,
          averageSpeed: _number(_averageController)!,
          freeFlowSpeed: _number(_freeFlowController)!,
          observedAt: _observedAt,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(sharedOnline && LocalDataStore.usesSharedBackend
              ? 'Traffic observation saved to Gridlock.'
              : 'Saved on this device. Start the Gridlock server to share it.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save this observation. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final observationTime = TimeOfDay.fromDateTime(_observedAt).format(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Traffic observation')),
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
                    Icon(Icons.speed_outlined,
                        size: 30, color: Color(0xFF176B5B)),
                    SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Observe a road',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(height: 4),
                          Text('Record passing traffic safely at one point.',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF5E6D67))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFF8A5A00)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Count vehicles at one fixed point only from a safe, stationary spot. Never count while driving; leave the count blank if you cannot observe safely.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF6F5526)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text('Road details',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roadController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Road name',
                    hintText: 'For example, Main Street',
                    prefixIcon: Icon(Icons.route_outlined)),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter the road name.'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: _numberField(
                          controller: _vehicleController,
                          label: '15-min count',
                          icon: Icons.directions_car_outlined,
                          whole: true,
                          allowZero: true,
                          optional: true)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _numberField(
                          controller: _lanesController,
                          label: 'Lanes counted',
                          icon: Icons.view_week_outlined,
                          whole: true,
                          optional: true)),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _directionController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Direction counted (if counting)',
                  hintText: 'For example, downtown-bound',
                  prefixIcon: Icon(Icons.turn_right_outlined),
                ),
              ),
              const SizedBox(height: 22),
              Text('Speed details',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text('Enter speeds in km/h.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF75817D))),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: _numberField(
                          controller: _highestController,
                          label: 'Highest speed',
                          icon: Icons.trending_up,
                          whole: false)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _numberField(
                          controller: _lowestController,
                          label: 'Lowest speed',
                          icon: Icons.trending_down,
                          whole: false)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: _numberField(
                          controller: _averageController,
                          label: 'Average speed',
                          icon: Icons.speed_outlined,
                          whole: false)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _numberField(
                          controller: _freeFlowController,
                          label: 'Free-flow speed',
                          icon: Icons.fast_forward_outlined,
                          whole: false)),
                ],
              ),
              const SizedBox(height: 18),
              _SummaryCard(
                title: 'Calculated snapshot',
                congestion: _congestion,
                flowPerLane: _flowPerLane,
                density: _estimatedDensity,
                background: colors.secondaryContainer,
              ),
              const SizedBox(height: 22),
              Text('Observation time',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 7, 8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8EEEB))),
                child: Row(
                  children: [
                    const Icon(Icons.schedule_outlined,
                        color: Color(0xFF176B5B)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('Observed at',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 3),
                          Text('$observationTime · filled automatically',
                              style: const TextStyle(
                                  fontSize: 11, color: Color(0xFF75817D)))
                        ])),
                    TextButton(
                        onPressed: _changeTime, child: const Text('Change')),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveObservation,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Saving...' : 'Save observation'),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                  LocalDataStore.usesSharedBackend
                      ? 'Observations sync with the local Gridlock service when connected.'
                      : 'Observations are stored on this device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF7A8681))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool whole,
    bool allowZero = false,
    bool optional = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: !whole),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (value) {
        if (optional && (value == null || value.trim().isEmpty)) return null;
        return _requiredNumber(value, whole: whole, allowZero: allowZero);
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.title,
      required this.congestion,
      required this.flowPerLane,
      required this.density,
      required this.background});

  final String title;
  final String? congestion;
  final double? flowPerLane;
  final double? density;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final congestionColor = switch (congestion) {
      'High' => const Color(0xFFB3261E),
      'Medium' => const Color(0xFF9A6700),
      'Low' => const Color(0xFF176B5B),
      _ => const Color(0xFF75817D),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _SummaryValue(
                  label: 'Congestion',
                  value: congestion ?? 'Add speeds',
                  color: congestionColor)),
          const SizedBox(width: 12),
          Expanded(
              child: _SummaryValue(
                  label: 'Hourly flow / lane (est.)',
                  value: flowPerLane == null
                      ? 'Optional count'
                      : flowPerLane!.toStringAsFixed(0),
                  color: const Color(0xFF18332D))),
        ]),
        const SizedBox(height: 10),
        _SummaryValue(
            label: 'Estimated vehicles / km / lane',
            value: density == null
                ? 'Add count, lanes and average speed'
                : density!.toStringAsFixed(1),
            color: const Color(0xFF18332D)),
        const SizedBox(height: 6),
        const Text('Density is estimated from flow ÷ average speed.',
            style: TextStyle(fontSize: 10, color: Color(0xFF5E6D67))),
      ]),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF5E6D67))),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      ]);
}
