import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'citizen_data.dart';
import 'report_details_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key, this.onReportChanged});
  final VoidCallback? onReportChanged;

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  String _filter = 'All';
  final _filters = const ['All', 'Submitted', 'In Progress', 'Completed'];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final reports = CitizenReport.samples.where((r) {
      if (_filter == 'All') {
        return true;
      }
      if (_filter == 'Submitted') {
        return r.status == 'Submitted' || r.status == 'Verified';
      }
      return r.status == _filter;
    }).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(
          width < 600 ? 20 : 36, 26, width < 600 ? 20 : 36, 36),
      children: [
        Text('My reports',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text('${CitizenReport.samples.length} reports submitted by you',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppTheme.graphite.withValues(alpha: .7))),
        const SizedBox(height: 18),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < _filters.length; i++)
                Padding(
                    padding: EdgeInsets.only(
                        right: i == _filters.length - 1 ? 0 : 8),
                    child: ChoiceChip(
                        label: Text(_filters[i]),
                        selected: _filter == _filters[i],
                        onSelected: (_) =>
                            setState(() => _filter = _filters[i])))
            ])),
        const SizedBox(height: 16),
        if (reports.isEmpty)
          const Card(
              child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No reports in this filter yet.'))))
        else
          for (final report in reports)
            ReportListTile(
                report: report,
                onTap: () async {
                  await openReportDetails(context, report);
                  if (mounted) {
                    setState(() {});
                    widget.onReportChanged?.call();
                  }
                }),
      ],
    );
  }
}

class ReportListTile extends StatelessWidget {
  const ReportListTile({super.key, required this.report, required this.onTap});
  final CitizenReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: AppTheme.lime.withValues(alpha: .5),
                      borderRadius: BorderRadius.circular(13)),
                  child: const Icon(Icons.report_problem_outlined)),
              const SizedBox(width: 13),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(report.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('${report.area} • ${report.road}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Wrap(
                        spacing: 7,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _StatusBadge(status: report.status),
                          Text(report.id,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                      color: AppTheme.graphite
                                          .withValues(alpha: .65)))
                        ])
                  ])),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
          color: reportStatusColor(status).withValues(alpha: .13),
          borderRadius: BorderRadius.circular(20)),
      child: Text(status,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: reportStatusColor(status), fontWeight: FontWeight.w800)));
}

Future<void> openReportDetails(BuildContext context, CitizenReport report) =>
    Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => ReportDetailsScreen(report: report)));
