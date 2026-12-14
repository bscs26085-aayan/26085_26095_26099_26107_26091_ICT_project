// The current Flutter SDK still provides the Material widgets here.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/survey_response.dart';
import '../services/local_data_store.dart';

class SurveyScreen extends StatefulWidget {
  const SurveyScreen({super.key});

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usualAreaController = TextEditingController();
  final _delayAreaController = TextEditingController();

  static const _ageGroups = [
    'Under 18',
    '18–24',
    '25–34',
    '35–44',
    '45–54',
    '55 or older',
  ];
  static const _transportModes = [
    'Car',
    'Motorcycle',
    'Bus',
    'Minibus / van',
    'Taxi / ride-hailing',
    'Bicycle',
    'Walking',
    'Other',
  ];
  static const _purposes = [
    'Work',
    'School / college',
    'Business',
    'Shopping',
    'Medical visit',
    'Social / leisure',
    'Other',
  ];
  static const _frequencies = [
    'Every day',
    '4–6 days a week',
    '1–3 days a week',
    'A few times a month',
    'Rarely',
  ];
  static const _timesOfDay = ['Morning', 'Midday', 'Evening', 'Night'];
  static const _causes = [
    'Wrong parking',
    'One-way violation',
    'Busy junction',
    'Peak-hour rush',
    'Road work',
    'Accident',
    'Other',
  ];
  static const _solutions = [
    'Enforce parking and road rules',
    'Improve traffic lights',
    'Add traffic wardens at busy times',
    'Improve public transport',
    'Road widening (last option)',
    'Flyover or underpass (last option)',
    'Other',
  ];

  String? _ageGroup;
  String? _transportMode;
  String? _purpose;
  String? _frequency;
  String? _cause;
  String? _solution;
  String? _publicTransportOpinion;
  final Set<String> _selectedTimes = {};
  int _impact = 5;
  bool _isSaving = false;

  @override
  void dispose() {
    _usualAreaController.dispose();
    _delayAreaController.dispose();
    super.dispose();
  }

  Future<void> _saveSurvey() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTimes.isEmpty) {
      _showMessage('Choose at least one time of day.');
      return;
    }
    if (_publicTransportOpinion == null) {
      _showMessage('Choose a public transport answer.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final sharedOnline = await LocalDataStore.saveSurveyResponse(
        SurveyResponse(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          ageGroup: _ageGroup,
          transportMode: _transportMode!,
          travelPurpose: _purpose!,
          usualArea: _usualAreaController.text.trim(),
          trafficFrequency: _frequency!,
          trafficTimes: _timesOfDay
              .where((time) => _selectedTimes.contains(time))
              .toList(),
          travelImpact: _impact,
          delayArea: _delayAreaController.text.trim(),
          jamCause: _cause!,
          bestSolution: _solution!,
          publicTransportConvenience: _publicTransportOpinion!,
          submittedAt: DateTime.now(),
        ),
      );
      if (!mounted) return;
      _showMessage(sharedOnline && LocalDataStore.usesSharedBackend
          ? 'Survey response saved to Gridlock.'
          : 'Saved on this device. Start the Gridlock server to share it.');
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) _showMessage('Could not save your response. Try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String get _impactDescription {
    if (_impact <= 3) return 'Small effect on my trip';
    if (_impact <= 7) return 'Noticeable effect on my trip';
    return 'Major effect on my trip';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Travel survey')),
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
                    Icon(Icons.poll_outlined,
                        size: 30, color: Color(0xFF176B5B)),
                    SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tell us about your commute',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(height: 4),
                          Text(
                              'Your answers help summarize local travel impact.',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF5E6D67))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text('About your trip',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              _dropdown(
                label: 'Age group (optional)',
                value: _ageGroup,
                options: _ageGroups,
                onChanged: (value) => setState(() => _ageGroup = value),
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 12),
              _dropdown(
                label: 'Main transport mode',
                value: _transportMode,
                options: _transportModes,
                onChanged: (value) => setState(() => _transportMode = value),
                icon: Icons.directions_transit_outlined,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              _dropdown(
                label: 'Usual travel purpose',
                value: _purpose,
                options: _purposes,
                onChanged: (value) => setState(() => _purpose = value),
                icon: Icons.flag_outlined,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _usualAreaController,
                label: 'Usual travel area',
                hint: 'For example, Northside',
                icon: Icons.place_outlined,
              ),
              const SizedBox(height: 12),
              _dropdown(
                label: 'How often do you face traffic?',
                value: _frequency,
                options: _frequencies,
                onChanged: (value) => setState(() => _frequency = value),
                icon: Icons.repeat,
                requiredField: true,
              ),
              const SizedBox(height: 20),
              Text('When and where',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              const Text('Select all times when you usually face traffic.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF75817D))),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _timesOfDay.map((time) {
                  return FilterChip(
                    label: Text(time),
                    selected: _selectedTimes.contains(time),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedTimes.add(time);
                      } else {
                        _selectedTimes.remove(time);
                      }
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _delayAreaController,
                label: 'Area causing the most delay',
                hint: 'Name a road, junction, or neighborhood',
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 20),
              Text('Traffic impact',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text('Effect on your travel',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text('$_impact / 10',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              Slider(
                value: _impact.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_impact',
                onChanged: (value) => setState(() => _impact = value.round()),
              ),
              Text(_impactDescription,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF66736F))),
              const SizedBox(height: 16),
              _dropdown(
                label: 'Main cause of jams you see',
                value: _cause,
                options: _causes,
                onChanged: (value) => setState(() => _cause = value),
                icon: Icons.warning_amber_rounded,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              _dropdown(
                label: 'Best solution in your view',
                value: _solution,
                options: _solutions,
                onChanged: (value) => setState(() => _solution = value),
                icon: Icons.lightbulb_outline,
                requiredField: true,
              ),
              const SizedBox(height: 20),
              Text('Public transport',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              const Text(
                  'Would better public transport make your trip more convenient?',
                  style: TextStyle(fontSize: 13, color: Color(0xFF5E6D67))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['Yes', 'No', 'Not sure'].map((answer) {
                  return ChoiceChip(
                    label: Text(answer),
                    selected: _publicTransportOpinion == answer,
                    onSelected: (_) =>
                        setState(() => _publicTransportOpinion = answer),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveSurvey,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Saving...' : 'Save survey response'),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                  LocalDataStore.usesSharedBackend
                      ? 'Responses sync with the local Gridlock service when connected.'
                      : 'Responses are stored on this device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF7A8681))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    required IconData icon,
    bool requiredField = false,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      items: options
          .map((option) => DropdownMenuItem(value: option, child: Text(option)))
          .toList(),
      onChanged: onChanged,
      validator: requiredField
          ? (choice) => choice == null ? 'Choose an answer.' : null
          : null,
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Enter an answer.' : null,
    );
  }
}
