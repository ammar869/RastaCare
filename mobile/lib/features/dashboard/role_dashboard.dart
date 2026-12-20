import 'package:flutter/material.dart';

import '../../app/theme.dart';

class RoleDashboard extends StatelessWidget {
  const RoleDashboard({super.key, required this.role, required this.subtitle});

  final String role;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1100
        ? 4
        : width >= 760
            ? 2
            : 1;
    final items = _dashboardData[role]!;
    return ListView(
      padding: EdgeInsets.fromLTRB(
          width < 600 ? 20 : 36, 28, width < 600 ? 20 : 36, 36),
      children: [
        Text('Welcome, $role',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(subtitle,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppTheme.graphite.withValues(alpha: 0.72))),
        const SizedBox(height: 26),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 12.0;
            final cardWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final item in items)
                  SizedBox(
                    width: cardWidth,
                    child: _MetricCard(item: item),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        Text('Today at a glance',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                for (var index = 0; index < _activity.length; index++) ...[
                  if (index > 0) const Divider(height: 20),
                  _ActivityRow(item: _activity[index]),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const _PreviewNote(),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.item});
  final ({String label, String value, String change, IconData icon}) item;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(item.label, style: Theme.of(context).textTheme.labelLarge),
              Icon(item.icon,
                  color: AppTheme.graphite.withValues(alpha: 0.75), size: 20),
            ]),
            const SizedBox(height: 18),
            Text(item.value,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(item.change,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.graphite.withValues(alpha: 0.68))),
          ]),
        ),
      );
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item});
  final ({String title, String detail, String status}) item;

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
                color: AppTheme.lime, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(item.detail,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppTheme.graphite.withValues(alpha: 0.7))),
        ])),
        const SizedBox(width: 8),
        Text(item.status,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
      ]);
}

class _PreviewNote extends StatelessWidget {
  const _PreviewNote();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppTheme.lime.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(12)),
        child: const Row(children: [
          Icon(Icons.lightbulb_outline, size: 20),
          SizedBox(width: 10),
          Expanded(
              child: Text(
                  'Sample dashboard preview. Switch roles from the navigation to explore each workspace.')),
        ]),
      );
}

const _activity = <({String title, String detail, String status})>[
  (
    title: 'Pothole reported',
    detail: 'Main Boulevard • 12 minutes ago',
    status: 'NEW'
  ),
  (
    title: 'Repair team dispatched',
    detail: 'Sector G-10 • Today, 9:20 AM',
    status: 'IN PROGRESS'
  ),
  (
    title: 'Road repair completed',
    detail: 'College Road • Today, 8:45 AM',
    status: 'DONE'
  ),
];

const _dashboardData = <String,
    List<({String label, String value, String change, IconData icon})>>{
  'Citizen': [
    (
      label: 'My reports',
      value: '04',
      change: '2 updates this week',
      icon: Icons.description_outlined
    ),
    (
      label: 'In progress',
      value: '02',
      change: 'Being reviewed by the city',
      icon: Icons.hourglass_top_rounded
    ),
    (
      label: 'Resolved',
      value: '02',
      change: 'Thanks for helping improve roads',
      icon: Icons.task_alt
    ),
  ],
  'Admin': [
    (
      label: 'Pending review',
      value: '18',
      change: '6 marked high priority',
      icon: Icons.rate_review_outlined
    ),
    (
      label: 'Verified today',
      value: '12',
      change: 'Across all service areas',
      icon: Icons.verified_outlined
    ),
    (
      label: 'Duplicates',
      value: '03',
      change: 'Merged with existing reports',
      icon: Icons.content_copy
    ),
  ],
  'Supervisor': [
    (
      label: 'Open assignments',
      value: '24',
      change: 'Across 8 repair teams',
      icon: Icons.assignment_outlined
    ),
    (
      label: 'Teams available',
      value: '06',
      change: '2 teams currently on site',
      icon: Icons.groups_outlined
    ),
    (
      label: 'Past target date',
      value: '03',
      change: 'Follow-up may be needed',
      icon: Icons.event_busy_outlined
    ),
  ],
  'Repair Team': [
    (
      label: 'My tasks',
      value: '06',
      change: '2 scheduled for today',
      icon: Icons.handyman_outlined
    ),
    (
      label: 'In progress',
      value: '02',
      change: 'Next update due by 2:00 PM',
      icon: Icons.pending_actions
    ),
    (
      label: 'Completed',
      value: '14',
      change: 'This month',
      icon: Icons.task_alt
    ),
  ],
  'Planner': [
    (
      label: 'Open reports',
      value: '126',
      change: 'Across 12 service areas',
      icon: Icons.location_city_outlined
    ),
    (
      label: 'Resolved this month',
      value: '84',
      change: 'Up 12% from last month',
      icon: Icons.trending_up
    ),
    (
      label: 'Priority hotspots',
      value: '05',
      change: 'Require additional attention',
      icon: Icons.warning_amber_outlined
    ),
  ],
};
