import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'citizen_data.dart';

class ReportDetailsScreen extends StatelessWidget {
  const ReportDetailsScreen({super.key, required this.report});
  final CitizenReport report;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report details')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
            height: 185,
            decoration: BoxDecoration(
                color: const Color(0xFFE3E0D6),
                borderRadius: BorderRadius.circular(18)),
            child: Stack(alignment: Alignment.center, children: [
              const Icon(Icons.location_on, size: 48, color: AppTheme.graphite),
              Positioned(
                  left: 12,
                  top: 12,
                  child: Chip(
                      avatar: const Icon(Icons.place, size: 16),
                      label: Text('${report.area}, Islamabad'))),
              Positioned(
                  right: 12,
                  bottom: 12,
                  child: FilledButton.tonalIcon(
                      onPressed: () => _showMap(context),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('View map')))
            ])),
        const SizedBox(height: 18),
        Text(report.title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        Text(report.id,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: AppTheme.graphite.withValues(alpha: .65))),
        const SizedBox(height: 16),
        _StatusSummary(status: report.status),
        const SizedBox(height: 22),
        Text('Report information',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Card(
            child: Column(children: [
          _InfoRow(label: 'Area', value: report.area),
          const Divider(height: 1),
          _InfoRow(label: 'Road', value: report.road),
          const Divider(height: 1),
          _InfoRow(label: 'Severity', value: report.severity),
          const Divider(height: 1),
          _InfoRow(label: 'Submitted', value: _date(report.date))
        ])),
        const SizedBox(height: 14),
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
                      Text(report.description)
                    ]))),
        const SizedBox(height: 22),
        Text('Status timeline',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        _Timeline(report: report),
        const SizedBox(height: 18),
        OutlinedButton.icon(
            onPressed: () => _showHelp(context),
            icon: const Icon(Icons.help_outline),
            label: const Text('Need help with this report?')),
      ])),
    );
  }

  void _showMap(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
              title: const Text('Report location'),
              content:
                  SizedBox(height: 180, child: _MapCanvas(marker: report.road)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'))
              ]));
  void _showHelp(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const SafeArea(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('We’re here to help',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text(
                        'For this preview, report support actions are not connected. Your report remains available in My reports.')
                  ]))));
}

class _StatusSummary extends StatelessWidget {
  const _StatusSummary({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: AppTheme.lime.withValues(alpha: .28),
          borderRadius: BorderRadius.circular(15)),
      child: Row(children: [
        const Icon(Icons.track_changes),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Current status', style: TextStyle(fontSize: 12)),
          Text(status,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))
        ])),
        const Icon(Icons.chevron_right)
      ]));
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        SizedBox(
            width: 95,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Expanded(
            child: Text(value,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700)))
      ]));
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.report});
  final CitizenReport report;
  @override
  Widget build(BuildContext context) {
    final stages = [
      ('Report submitted', 'Your report was received', true),
      ('Under review', 'The road team checked the details', true),
      (
        'Repair in progress',
        'A repair crew has been assigned',
        report.status == 'In Progress' || report.status == 'Completed'
      ),
      (
        'Completed',
        'The reported damage was repaired',
        report.status == 'Completed'
      )
    ];
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              for (var i = 0; i < stages.length; i++)
                _TimelineItem(
                    title: stages[i].$1,
                    detail: stages[i].$2,
                    active: stages[i].$3,
                    last: i == stages.length - 1)
            ])));
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem(
      {required this.title,
      required this.detail,
      required this.active,
      required this.last});
  final String title;
  final String detail;
  final bool active;
  final bool last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
            width: 28,
            child: Column(children: [
              Icon(active ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 20,
                  color: active
                      ? AppTheme.graphite
                      : AppTheme.graphite.withValues(alpha: .35)),
              if (!last)
                Expanded(
                    child: Container(
                        width: 2,
                        color: AppTheme.graphite.withValues(alpha: .18)))
            ])),
        const SizedBox(width: 10),
        Expanded(
            child: Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(detail, style: Theme.of(context).textTheme.bodySmall)
                    ])))
      ]));
}

String _date(DateTime date) => '${date.day} ${_month(date.month)} ${date.year}';
String _month(int month) => const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ][month - 1];

class _MapCanvas extends StatelessWidget {
  const _MapCanvas({required this.marker});
  final String marker;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: _MapPainter()),
        const Center(
            child:
                Icon(Icons.location_pin, size: 48, color: AppTheme.graphite)),
        Positioned(
            bottom: 9,
            left: 9,
            child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: AppTheme.stone,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(marker,
                    style: const TextStyle(fontWeight: FontWeight.w700))))
      ]));
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFE8E5DA), BlendMode.src);
    final road = Paint()
      ..color = const Color(0xFFFAF9F5)
      ..strokeWidth = 17
      ..style = PaintingStyle.stroke;
    for (final points in [
      [
        Offset(0, size.height * .7),
        Offset(size.width * .4, size.height * .55),
        Offset(size.width, size.height * .3)
      ],
      [
        Offset(size.width * .25, 0),
        Offset(size.width * .48, size.height),
      ],
      [Offset(0, size.height * .2), Offset(size.width, size.height * .75)]
    ]) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, road);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
