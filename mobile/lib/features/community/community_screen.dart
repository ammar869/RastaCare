import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../citizen/citizen_data.dart';
import '../citizen/report_details_screen.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final active = CitizenReport.samples
        .where((r) => r.status != 'Completed')
        .toList();
    final completed = CitizenReport.samples
        .where((r) => r.status == 'Completed')
        .toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.stone,
        appBar: AppBar(
          backgroundColor: AppTheme.graphite,
          foregroundColor: Colors.white,
          title: const Text(
            'Community Feed',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: const TabBar(
            labelColor: AppTheme.lime,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppTheme.lime,
            tabs: [
              Tab(text: 'Active Issues'),
              Tab(text: 'Completed Repairs'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _CommunityReportList(
              reports: active,
              emptyText: 'No active community reports right now.',
            ),
            _CommunityReportList(
              reports: completed,
              emptyText: 'No completed repairs yet.',
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityReportList extends StatelessWidget {
  const _CommunityReportList({
    required this.reports,
    required this.emptyText,
  });

  final List<CitizenReport> reports;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (reports.isEmpty) {
      return Center(child: Text(emptyText));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
      itemCount: reports.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final report = reports[index];
        return Card(
          color: Colors.white,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.stone,
              foregroundColor: AppTheme.graphite,
              child: const Icon(Icons.location_on_outlined),
            ),
            title: Text(
              report.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${report.area} • ${report.road}\n${report.severity} severity • ${report.status}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReportDetailsScreen(report: report),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
