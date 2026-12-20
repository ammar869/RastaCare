import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../citizen/citizen_data.dart';
import '../citizen/report_details_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.onReportChanged,
    this.workspaceNames = const [],
    this.onSelectWorkspace,
    this.onSignOut,
  });

  final VoidCallback onReportChanged;
  final List<String> workspaceNames;
  final ValueChanged<String>? onSelectWorkspace;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final reports = CitizenReport.samples;
    final verifiedCount =
        reports.where((r) => r.status == 'Completed' || r.status == 'Verified').length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppTheme.stone,
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF2B302C), Color(0xFF474E48)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: AppTheme.stone,
                          child: Icon(Icons.person,
                              size: 34, color: AppTheme.graphite),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Haseeb Ahmad',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@haseeb_ahmad • Islamabad',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .8),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF2B705),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Active Contributor',
                                  style: TextStyle(
                                    color: AppTheme.graphite,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (onSignOut != null)
                          IconButton(
                            tooltip: 'Sign out',
                            icon: const Icon(Icons.logout, color: Colors.white),
                            onPressed: onSignOut,
                          ),
                      ],
                    ),
                  ),
                  if (workspaceNames.isNotEmpty && onSelectWorkspace != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Staff Workspaces',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final name in workspaceNames)
                                    ActionChip(
                                      avatar: Icon(
                                        name == 'Admin'
                                            ? Icons.fact_check_outlined
                                            : name == 'Supervisor'
                                                ? Icons.assignment_ind_outlined
                                                : name == 'Repair Team'
                                                    ? Icons.construction_outlined
                                                    : Icons.insights_outlined,
                                        size: 18,
                                      ),
                                      label: Text(name),
                                      onPressed: () => onSelectWorkspace!(name),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            value: '${reports.length}',
                            label: 'Reports',
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: _StatTile(
                            value: '5',
                            label: 'Confirmations',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            value: '$verifiedCount',
                            label: 'Verified fixes',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const TabBar(
                    labelColor: AppTheme.graphite,
                    unselectedLabelColor: Color(0xFF6B6E68),
                    indicatorColor: Color(0xFFE5A900),
                    indicatorWeight: 3,
                    tabs: [
                      Tab(text: 'My Reports'),
                      Tab(text: 'Saved'),
                      Tab(text: 'Impact'),
                    ],
                  ),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _MyReportsTab(reports: reports, onReportChanged: onReportChanged),
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Bookmarked road issues will appear here.'),
                ),
              ),
              _ImpactTab(
                totalReports: reports.length,
                resolvedCount: verifiedCount,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.graphite.withValues(alpha: .08)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.graphite.withValues(alpha: .7),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyReportsTab extends StatelessWidget {
  const _MyReportsTab({
    required this.reports,
    required this.onReportChanged,
  });

  final List<CitizenReport> reports;
  final VoidCallback onReportChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
      children: [
        for (final report in reports) ...[
          Card(
            color: Colors.white,
            child: ListTile(
              title: Text(report.title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle:
                  Text('${report.id} • ${report.area} • ${report.road}'),
              trailing: Chip(
                label: Text(report.status,
                    style: const TextStyle(fontSize: 11.5)),
              ),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReportDetailsScreen(report: report),
                  ),
                );
                onReportChanged();
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ImpactTab extends StatelessWidget {
  const _ImpactTab({required this.totalReports, required this.resolvedCount});
  final int totalReports;
  final int resolvedCount;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
      children: [
        Card(
          color: Colors.white,
          child: ListTile(
            leading: const Icon(Icons.verified, color: Color(0xFF2E7D32)),
            title: const Text('Verified Road Fixes'),
            subtitle: Text(
                '$resolvedCount of $totalReports submitted issues resolved or verified.'),
          ),
        ),
      ],
    );
  }
}
