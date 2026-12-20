import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../app/theme.dart';
import '../map/osm_map_widget.dart';
import 'citizen_data.dart';

class ReportWizardScreen extends StatefulWidget {
  const ReportWizardScreen({super.key});

  @override
  State<ReportWizardScreen> createState() => _ReportWizardScreenState();
}

class _ReportWizardScreenState extends State<ReportWizardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  int _step = 0;
  String? _area;
  String? _road;
  String _category = 'Pothole';
  String _severity = 'Medium';
  bool _photoAdded = false;
  LatLng? _selectedLatLng;

  LatLng get _focusCenter =>
      _area != null ? (islamabadAreaCenters[_area] ?? kIslamabadCenter) : kIslamabadCenter;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Scaffold(
      appBar: AppBar(title: const Text('Report road damage')),
      body: SafeArea(
          child: Column(children: [
        _WizardHeader(step: _step),
        Expanded(
            child: Form(
                key: _formKey,
                child: ListView(
                    padding: EdgeInsets.fromLTRB(
                        compact ? 20 : 36, 16, compact ? 20 : 36, 24),
                    children: [
                      Text(_stepTitles[_step],
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(_stepDescriptions[_step],
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  color:
                                      AppTheme.graphite.withValues(alpha: .7))),
                      const SizedBox(height: 20),
                      if (_step == 0) _locationStep(context),
                      if (_step == 1) _detailsStep(context),
                      if (_step == 2) _reviewStep(context),
                    ]))),
        _WizardActions(
            onBack: _step == 0 ? null : _back,
            onNext: _step == 2 ? _submit : _next,
            label: _step == 2 ? 'Submit report' : 'Continue'),
      ])),
    );
  }

  Widget _locationStep(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DropdownButtonFormField<String>(
          initialValue: _area,
          decoration: const InputDecoration(
              labelText: 'Area / sector',
              prefixIcon: Icon(Icons.location_city_outlined)),
          items: islamabadAreas.keys
              .map((area) => DropdownMenuItem(value: area, child: Text(area)))
              .toList(),
          validator: (value) => value == null ? 'Choose the area' : null,
          onChanged: (value) => setState(() {
            _area = value;
            _road = null;
          }),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _road,
          decoration: const InputDecoration(
              labelText: 'Road or street', prefixIcon: Icon(Icons.add_road)),
          items: (_area == null ? const <String>[] : islamabadAreas[_area]!)
              .map((road) => DropdownMenuItem(value: road, child: Text(road)))
              .toList(),
          validator: (value) => value == null ? 'Choose the road' : null,
          onChanged:
              _area == null ? null : (value) => setState(() => _road = value),
        ),
        const SizedBox(height: 19),
        Row(children: [
          Expanded(
            child: Text('Pin the location',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
          ),
          TextButton.icon(
              onPressed: () => setState(() => _selectedLatLng = _focusCenter),
              icon: const Icon(Icons.my_location, size: 18),
              label: const Text('Use area center'))
        ]),
        OsmPinPickerMap(
            selectedLocation: _selectedLatLng,
            focusCenter: _focusCenter,
            onLocationSelected: (coords) =>
                setState(() => _selectedLatLng = coords)),
        const SizedBox(height: 8),
        Text(
            _selectedLatLng != null
                ? 'Pinned at ${_selectedLatLng!.latitude.toStringAsFixed(5)}, ${_selectedLatLng!.longitude.toStringAsFixed(5)}. Tap map to adjust.'
                : 'Tap anywhere on the OpenStreetMap view to place a location pin.',
            style: Theme.of(context).textTheme.bodySmall),
      ]);

  Widget _detailsStep(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
            controller: _description,
            maxLines: 4,
            maxLength: 300,
            decoration: const InputDecoration(
                labelText: 'What is the road issue?',
                hintText: 'Describe the damage and nearby landmarks',
                alignLabelWithHint: true),
            validator: (value) => (value == null || value.trim().length < 10)
                ? 'Add a short description (at least 10 characters)'
                : null),
        const SizedBox(height: 17),
        Text('Category',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final cat in ['Pothole', 'Crack', 'Broken Edge', 'Flooding', 'Signage'])
            ChoiceChip(
                label: Text(cat),
                selected: _category == cat,
                onSelected: (_) => setState(() => _category = cat))
        ]),
        const SizedBox(height: 17),
        Text('How serious is it?',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final level in ['Low', 'Medium', 'High', 'Critical'])
            ChoiceChip(
                label: Text(level),
                selected: _severity == level,
                onSelected: (_) => setState(() => _severity = level))
        ]),
        const SizedBox(height: 8),
        Text('Choose the level that best describes the visible road damage.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 20),
        Text('Add a photo',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _PhotoPicker(
            isAdded: _photoAdded,
            onCamera: () => _choosePhoto('Camera'),
            onGallery: () => _choosePhoto('Gallery')),
      ]);

  Widget _reviewStep(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Card(
            child: Column(children: [
          _ReviewRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: '${_area ?? '—'} • ${_road ?? '—'}'),
          const Divider(height: 1),
          _ReviewRow(
              icon: Icons.warning_amber_outlined,
              label: 'Severity',
              value: _severity),
          const Divider(height: 1),
          _ReviewRow(
              icon: Icons.photo_outlined,
              label: 'Photo',
              value: _photoAdded
                  ? 'Photo attached (preview)'
                  : 'No photo attached')
        ])),
        const SizedBox(height: 12),
        Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Description',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 7),
                      Text(_description.text)
                    ]))),
        const SizedBox(height: 12),
        const Text(
            'Submitting creates a local preview report for this prototype. No information is sent to a server.'),
      ]);

  void _next() {
    if (_step == 0 && _selectedLatLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tap the map to place the report location.')));
      return;
    }
    final stepIsValid = _step == 0
        ? _area != null && _road != null
        : (_formKey.currentState?.validate() ?? false);
    if (_step < 2 && stepIsValid) {
      FocusScope.of(context).unfocus();
      setState(() => _step++);
    }
  }

  void _back() => setState(() => _step--);

  void _choosePhoto(String source) {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add a photo',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                          '$source access is represented with a local sample in this preview.'),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            setState(() => _photoAdded = true);
                          },
                          icon: Icon(source == 'Camera'
                              ? Icons.camera_alt_outlined
                              : Icons.photo_library_outlined),
                          label: const Text('Attach sample photo')),
                      if (_photoAdded)
                        TextButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              setState(() => _photoAdded = false);
                            },
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remove attached photo'))
                    ]))));
  }

  void _submit() {
    final report = CitizenReport(
        id: 'RDR-2026-${150 + CitizenReport.samples.length}',
        title: _description.text.trim().split('\n').first,
        area: _area!,
        road: _road!,
        severity: _severity,
        status: 'Submitted',
        date: DateTime.now(),
        description: _description.text.trim(),
        category: _category,
        latitude: _selectedLatLng?.latitude,
        longitude: _selectedLatLng?.longitude);
    CitizenReport.samples.insert(0, report);
    Navigator.of(context).pop(report);
  }
}

const _stepTitles = [
  'Where is the damage?',
  'Tell us what happened',
  'Check your report'
];
const _stepDescriptions = [
  'Choose the Islamabad area and mark the approximate road location.',
  'Add a few details so the road team understands the issue.',
  'Review the information before saving your report.'
];

class _WizardHeader extends StatelessWidget {
  const _WizardHeader({required this.step});
  final int step;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 0),
      child: Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(
              child: Padding(
                  padding: EdgeInsets.only(right: i == 2 ? 0 : 7),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            height: 5,
                            decoration: BoxDecoration(
                                color: i <= step
                                    ? AppTheme.graphite
                                    : AppTheme.graphite.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(8))),
                        const SizedBox(height: 7),
                        Text('STEP ${i + 1}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                    fontWeight: i == step
                                        ? FontWeight.w800
                                        : FontWeight.w500))
                      ])))
      ]));
}

class _WizardActions extends StatelessWidget {
  const _WizardActions(
      {required this.onBack, required this.onNext, required this.label});
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      decoration: BoxDecoration(
          color: AppTheme.stone,
          border: Border(
              top:
                  BorderSide(color: AppTheme.graphite.withValues(alpha: .12)))),
      child: Row(children: [
        if (onBack != null)
          OutlinedButton(onPressed: onBack, child: const Text('Back')),
        const Spacer(),
        FilledButton.icon(
            onPressed: onNext,
            icon: Icon(
                label == 'Submit report' ? Icons.check : Icons.arrow_forward),
            label: Text(label))
      ]));
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker(
      {required this.isAdded, required this.onCamera, required this.onGallery});
  final bool isAdded;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.graphite.withValues(alpha: .2))),
      child: isAdded
          ? Row(children: [
              Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                      color: AppTheme.lime.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.image_outlined)),
              const SizedBox(width: 12),
              const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('road_damage_sample.jpg',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('Sample photo attached',
                        style: TextStyle(fontSize: 12))
                  ])),
              IconButton(
                  onPressed: onGallery,
                  icon: const Icon(Icons.edit_outlined,
                      semanticLabel: 'Change photo'))
            ])
          : Column(children: [
              const Icon(Icons.add_photo_alternate_outlined, size: 34),
              const SizedBox(height: 7),
              const Text('A clear photo helps the repair team'),
              const SizedBox(height: 13),
              Wrap(spacing: 9, children: [
                OutlinedButton.icon(
                    onPressed: onCamera,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Camera')),
                OutlinedButton.icon(
                    onPressed: onGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'))
              ])
            ]));
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow(
      {required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.all(15),
      child: Row(children: [
        Icon(icon),
        const SizedBox(width: 12),
        SizedBox(
            width: 75,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Expanded(
            child: Text(value,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700)))
      ]));
}
