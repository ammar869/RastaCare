import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../app/theme.dart';
import '../citizen/citizen_data.dart';
import '../map/osm_map_widget.dart';
import 'operations_data.dart';

class OperationsWorkspace extends StatefulWidget {
  const OperationsWorkspace({super.key, required this.role});
  final String role;

  @override
  State<OperationsWorkspace> createState() => _OperationsWorkspaceState();
}

class _OperationsWorkspaceState extends State<OperationsWorkspace> {
  int _revision = 0;
  void _refresh() => setState(() => _revision++);

  @override
  Widget build(BuildContext context) {
    switch (widget.role) {
      case 'Admin':
        return _AdminWorkspace(key: ValueKey(_revision), refresh: _refresh);
      case 'Supervisor':
        return _SupervisorWorkspace(
            key: ValueKey(_revision), refresh: _refresh);
      case 'Repair Team':
        return _CrewWorkspace(key: ValueKey(_revision), refresh: _refresh);
      default:
        return _PlannerWorkspace(key: ValueKey(_revision));
    }
  }
}

class _WorkspaceFrame extends StatelessWidget {
  const _WorkspaceFrame(
      {required this.title, required this.subtitle, required this.children});
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return ListView(
        padding: EdgeInsets.fromLTRB(
            width < 600 ? 20 : 36, 26, width < 600 ? 20 : 36, 36),
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(subtitle,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.graphite.withValues(alpha: .7))),
          const SizedBox(height: 20),
          ...children
        ]);
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.values});
  final List<({String label, String value, IconData icon})> values;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final count = constraints.maxWidth > 900
            ? values.length
            : constraints.maxWidth > 560
                ? 2
                : 1;
        final width = (constraints.maxWidth - (count - 1) * 10) / count;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final item in values)
            SizedBox(
                width: width,
                child: Card(
                    child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(children: [
                          Icon(item.icon),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(item.label,
                                  style:
                                      Theme.of(context).textTheme.bodySmall)),
                          Text(item.value,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800))
                        ]))))
        ]);
      });
}

class _AdminWorkspace extends StatefulWidget {
  const _AdminWorkspace({super.key, required this.refresh});
  final VoidCallback refresh;

  @override
  State<_AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<_AdminWorkspace> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final pending = RoadWorkItem.items
        .where((item) => item.status == 'Pending Review')
        .toList();
    final verifiedCount = RoadWorkItem.items
        .where((i) =>
            i.status == 'Verified' ||
            i.status == 'Assigned' ||
            i.status == 'In Progress' ||
            i.status == 'Completed')
        .length;

    return _WorkspaceFrame(
      title: 'Verification queue',
      subtitle:
          'Manage incoming reports, user roles, municipal areas, and repair teams.',
      children: [
        _StatsRow(values: [
          (
            label: 'Awaiting review',
            value: '${pending.length}',
            icon: Icons.rate_review_outlined
          ),
          (
            label: 'Verified reports',
            value: '$verifiedCount',
            icon: Icons.verified_outlined
          ),
          (
            label: 'Users',
            value: '${AdminUserAccount.users.length}',
            icon: Icons.people_outline
          ),
          (
            label: 'Active teams',
            value:
                '${RepairTeamRecord.records.where((t) => t.isActive).length}',
            icon: Icons.construction_outlined
          ),
        ]),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Verification Queue'),
              selected: _section == 0,
              onSelected: (_) => setState(() => _section = 0),
            ),
            ChoiceChip(
              label: const Text('Users & Roles'),
              selected: _section == 1,
              onSelected: (_) => setState(() => _section = 1),
            ),
            ChoiceChip(
              label: const Text('Areas & Weights'),
              selected: _section == 2,
              onSelected: (_) => setState(() => _section = 2),
            ),
            ChoiceChip(
              label: const Text('Repair Teams'),
              selected: _section == 3,
              onSelected: (_) => setState(() => _section = 3),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (_section == 0) ...[
          for (final item in pending)
            _AdminReportCard(item: item, onChanged: widget.refresh),
          if (pending.isEmpty)
            const _EmptyMessage(
              icon: Icons.task_alt,
              text: 'All caught up. No reports need review.',
            ),
        ] else if (_section == 1) ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _showInviteUserDialog(context),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add / Invite Staff'),
            ),
          ),
          const SizedBox(height: 12),
          for (final user in AdminUserAccount.users)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          user.email,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DropdownButton<String>(
                          value: user.role,
                          items: [
                            for (final r in AdminUserAccount.availableRoles)
                              DropdownMenuItem(value: r, child: Text(r)),
                          ],
                          onChanged: (next) {
                            if (next == null) return;
                            setState(() {
                              user.role = next;
                              if (next != 'crew') {
                                user.teamName = null;
                              } else {
                                user.teamName ??=
                                    RepairTeamRecord.records.first.name;
                              }
                            });
                          },
                        ),
                        if (user.role == 'crew')
                          DropdownButton<String>(
                            value: user.teamName ??
                                RepairTeamRecord.records.first.name,
                            items: [
                              for (final t in RepairTeamRecord.records)
                                DropdownMenuItem(
                                  value: t.name,
                                  child: Text(t.name),
                                ),
                            ],
                            onChanged: (team) {
                              if (team == null) return;
                              setState(() => user.teamName = team);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ] else if (_section == 2) ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _showAddAreaDialog(context),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add Area'),
            ),
          ),
          const SizedBox(height: 12),
          for (final area in MunicipalArea.areas)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  '${area.name} (${area.zoneCode})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Traffic importance: ${area.trafficImportance}/5 (30% priority weight)',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: area.trafficImportance > 1
                          ? () => setState(() => area.trafficImportance--)
                          : null,
                    ),
                    Text(
                      '${area.trafficImportance}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: area.trafficImportance < 5
                          ? () => setState(() => area.trafficImportance++)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
        ] else ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _showAddTeamDialog(context),
              icon: const Icon(Icons.group_add_outlined),
              label: const Text('Add Repair Team'),
            ),
          ),
          const SizedBox(height: 12),
          for (final team in RepairTeamRecord.records)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: SwitchListTile(
                title: Text(
                  team.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(team.specialization),
                value: team.isActive,
                onChanged: (val) => setState(() => team.isActive = val),
              ),
            ),
        ],
      ],
    );
  }

  void _showInviteUserDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    var role = 'supervisor';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add / Invite Staff'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: [
                  for (final r in AdminUserAccount.availableRoles)
                    DropdownMenuItem(value: r, child: Text(r)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => role = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    emailCtrl.text.trim().isEmpty) {
                  return;
                }
                setState(() {
                  AdminUserAccount.users.insert(
                    0,
                    AdminUserAccount(
                      id: 'usr-${AdminUserAccount.users.length + 1}',
                      fullName: nameCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      role: role,
                      teamName: role == 'crew'
                          ? RepairTeamRecord.records.first.name
                          : null,
                    ),
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAreaDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    var importance = 3;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Municipal Area'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Area name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Zone code'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: importance,
                decoration:
                    const InputDecoration(labelText: 'Traffic importance (1-5)'),
                items: [
                  for (var i = 1; i <= 5; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => importance = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    codeCtrl.text.trim().isEmpty) {
                  return;
                }
                setState(() {
                  MunicipalArea.areas.add(
                    MunicipalArea(
                      name: nameCtrl.text.trim(),
                      zoneCode: codeCtrl.text.trim().toUpperCase(),
                      trafficImportance: importance,
                    ),
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTeamDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final specCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Repair Team'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Team name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: specCtrl,
              decoration: const InputDecoration(labelText: 'Specialization'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              setState(() {
                RepairTeamRecord.records.add(
                  RepairTeamRecord(
                    name: nameCtrl.text.trim(),
                    specialization: specCtrl.text.trim().isEmpty
                        ? 'General Road Repair'
                        : specCtrl.text.trim(),
                  ),
                );
              });
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _AdminReportCard extends StatelessWidget {
  const _AdminReportCard({required this.item, required this.onChanged});
  final RoadWorkItem item;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CircleAvatar(
                  backgroundColor: AppTheme.lime,
                  foregroundColor: AppTheme.graphite,
                  child: Icon(Icons.warning_amber_outlined)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.issue,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('${item.road} • ${item.area} • ${item.id}',
                        style: Theme.of(context).textTheme.bodySmall)
                  ])),
              _SeverityBadge(item.severity)
            ]),
            const SizedBox(height: 12),
            Text(
                'Reported ${shortDate(item.reported)} • Safety risk ${item.safetyRisk}/5 • ${item.score.toStringAsFixed(1)} priority',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 14),
            Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                      onPressed: () => _review(context),
                      child: const Text('Review details')),
                  TextButton(
                      onPressed: () => _resolve(context, 'Duplicate'),
                      child: const Text('Duplicate')),
                  FilledButton(
                      onPressed: () => _verify(context),
                      child: const Text('Verify report'))
                ]),
          ])));

  void _review(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => _ReviewDialog(
          item: item,
          onSave: (severity, risk) {
            item.severity = severity;
            item.safetyRisk = risk;
            item.score = (item.score * .8) + (risk * 4);
            Navigator.pop(context);
            onChanged();
          }));

  void _verify(BuildContext context) {
    item.status = 'Verified';
    onChanged();
  }

  void _resolve(BuildContext context, String status) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
              title: Text('Mark report $status?'),
              content: Text(
                  '${item.id} will be marked as $status in this local preview.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () {
                      item.status = status;
                      Navigator.pop(context);
                      onChanged();
                    },
                    child: Text('Mark $status'))
              ]));
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({required this.item, required this.onSave});
  final RoadWorkItem item;
  final void Function(String severity, int risk) onSave;
  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  late String severity = widget.item.severity;
  late int risk = widget.item.safetyRisk;
  late final TextEditingController _remarksController =
      TextEditingController(text: widget.item.notes);

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Widget _buildPhotoPreview() {
    final path = widget.item.photoPath;
    if (path == null || path.isEmpty) {
      return Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.stone,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text('No damage photo attached'),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: path.startsWith('http')
          ? Image.network(
              path,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 120,
                color: AppTheme.stone,
                child: const Center(child: Text('Photo unavailable')),
              ),
            )
          : Image.asset(
              path,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final hasCoords = item.latitude != null && item.longitude != null;
    final coords = hasCoords ? LatLng(item.latitude!, item.longitude!) : null;

    return AlertDialog(
      title: Text('Review ${item.id}'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.issue,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(label: Text(item.category ?? 'Pothole')),
                  Chip(label: Text('By ${item.reporterName ?? 'Citizen'}')),
                  Chip(label: Text('${item.confirmations ?? 1} report(s)')),
                  Chip(label: Text('Reported ${shortDate(item.reported)}')),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Damage Photo',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              _buildPhotoPreview(),
              const SizedBox(height: 14),
              Text(
                'Location',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${item.road} • ${item.area}'
                '${hasCoords ? ' (${item.latitude!.toStringAsFixed(4)}, ${item.longitude!.toStringAsFixed(4)})' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (coords != null) ...[
                const SizedBox(height: 8),
                OsmPinPickerMap(
                  selectedLocation: coords,
                  focusCenter: coords,
                  height: 150,
                  onLocationSelected: (_) {},
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'Description',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.stone,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.description ??
                      'Reported road surface damage causing traffic slowdown and hazard for commuters.',
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: severity,
                decoration:
                    const InputDecoration(labelText: 'Confirm severity'),
                items: ['Low', 'Medium', 'High', 'Critical']
                    .map((value) =>
                        DropdownMenuItem(value: value, child: Text(value)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => severity = value ?? severity),
              ),
              const SizedBox(height: 12),
              Text('Safety risk: $risk / 5'),
              Slider(
                value: risk.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: '$risk',
                onChanged: (value) => setState(() => risk = value.round()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _remarksController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Admin remarks (optional)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            widget.item.notes = _remarksController.text.trim();
            widget.onSave(severity, risk);
          },
          child: const Text('Save review'),
        ),
      ],
    );
  }
}

class _SupervisorWorkspace extends StatefulWidget {
  const _SupervisorWorkspace({super.key, required this.refresh});
  final VoidCallback refresh;
  @override
  State<_SupervisorWorkspace> createState() => _SupervisorWorkspaceState();
}

class _SupervisorWorkspaceState extends State<_SupervisorWorkspace>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);
  bool _myAreasOnly = false;
  bool _delayedOnly = false;
  static const _myAreas = {'F-7', 'I-8'};

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  bool _matchesScope(RoadWorkItem item) {
    if (_myAreasOnly && !_myAreas.contains(item.area)) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ready = RoadWorkItem.items
        .where((i) => i.status == 'Verified' && _matchesScope(i))
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final allAssigned = RoadWorkItem.items
        .where((i) =>
            (i.status == 'Assigned' ||
                i.status == 'In Progress' ||
                i.status == 'Completed') &&
            _matchesScope(i))
        .toList();

    final assigned = _delayedOnly
        ? allAssigned.where((i) => i.delayed).toList()
        : allAssigned;
    final delayed = allAssigned.where((i) => i.delayed).toList();

    return _WorkspaceFrame(
      title: 'Team dispatch',
      subtitle:
          'Assign verified road repairs across your areas, reschedule delays, and balance crew workload.',
      children: [
        _StatsRow(values: [
          (
            label: 'Ready to assign',
            value: '${ready.length}',
            icon: Icons.playlist_add_check
          ),
          (
            label: 'Active work',
            value: '${allAssigned.where((i) => i.status != 'Completed').length}',
            icon: Icons.groups_outlined
          ),
          (
            label: 'Delayed',
            value: '${delayed.length}',
            icon: Icons.event_busy_outlined
          ),
        ]),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All Areas'),
              selected: !_myAreasOnly,
              onSelected: (_) => setState(() => _myAreasOnly = false),
            ),
            ChoiceChip(
              label: Text('My Areas (${_myAreas.join(', ')})'),
              selected: _myAreasOnly,
              onSelected: (_) => setState(() => _myAreasOnly = true),
            ),
            FilterChip(
              label: const Text('Delayed only'),
              selected: _delayedOnly,
              onSelected: (v) => setState(() => _delayedOnly = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              TabBar(
                controller: _tabs,
                tabs: const [
                  Tab(text: 'Prioritized queue'),
                  Tab(text: 'Assigned & delayed'),
                  Tab(text: 'Team workload'),
                ],
              ),
              SizedBox(
                height: 440,
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    ready.isEmpty
                        ? const _EmptyMessage(
                            icon: Icons.task_alt,
                            text: 'No verified reports are waiting for a team.',
                          )
                        : ListView(
                            padding: const EdgeInsets.all(12),
                            children: [
                              for (final item in ready)
                                _DispatchCard(
                                  item: item,
                                  onAssign: () => _assign(item),
                                ),
                            ],
                          ),
                    assigned.isEmpty
                        ? const _EmptyMessage(
                            icon: Icons.assignment_outlined,
                            text: 'No matching repair assignments.',
                          )
                        : ListView(
                            padding: const EdgeInsets.all(12),
                            children: [
                              for (final item in assigned)
                                Column(
                                  children: [
                                    _AssignmentSummary(item: item),
                                    if (item.status != 'Completed')
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: TextButton.icon(
                                            onPressed: () => _assign(item),
                                            icon: const Icon(
                                                Icons.swap_horiz,
                                                size: 18),
                                            label: const Text(
                                                'Reassign / Reschedule'),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                    ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        for (final team in RepairTeamRecord.records) ...[
                          Builder(
                            builder: (context) {
                              final teamItems = RoadWorkItem.items
                                  .where((i) => i.team == team.name)
                                  .toList();
                              final activeCount = teamItems
                                  .where((i) =>
                                      i.status == 'Assigned' ||
                                      i.status == 'In Progress')
                                  .length;
                              final delayedCount =
                                  teamItems.where((i) => i.delayed).length;
                              final doneCount = teamItems
                                  .where((i) => i.status == 'Completed')
                                  .length;
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: team.isActive
                                        ? AppTheme.lime
                                        : Colors.grey.shade300,
                                    foregroundColor: AppTheme.graphite,
                                    child: const Icon(Icons.construction),
                                  ),
                                  title: Text(
                                    team.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    '${team.specialization}\n'
                                    'Active: $activeCount • Delayed: $delayedCount • Completed: $doneCount',
                                  ),
                                  isThreeLine: true,
                                  trailing: Chip(
                                    label: Text(
                                      team.isActive ? 'Active' : 'Inactive',
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _assign(RoadWorkItem item) async {
    final result = await showDialog<({String team, DateTime date})>(
      context: context,
      builder: (_) => _AssignDialog(),
    );
    if (result != null) {
      item.team = result.team;
      item.targetDate = result.date;
      if (item.status == 'Verified') {
        item.status = 'Assigned';
      }
      widget.refresh();
    }
  }
}

class _DispatchCard extends StatelessWidget {
  const _DispatchCard({required this.item, required this.onAssign});
  final RoadWorkItem item;
  final VoidCallback onAssign;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
          padding: const EdgeInsets.all(15),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(item.issue,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800))),
              _SeverityBadge(item.severity)
            ]),
            const SizedBox(height: 5),
            Text('${item.road} • ${item.area} • ${item.id}'),
            const SizedBox(height: 5),
            Text(
                'Priority ${item.score.toStringAsFixed(1)}  •  Safety risk ${item.safetyRisk}/5',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                    onPressed: onAssign,
                    icon: const Icon(Icons.group_add_outlined),
                    label: const Text('Assign team')))
          ])));
}

class _AssignDialog extends StatefulWidget {
  @override
  State<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends State<_AssignDialog> {
  String? _team;
  DateTime _date = DateTime.now().add(const Duration(days: 5));
  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Assign repair team'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
                initialValue: _team,
                decoration: const InputDecoration(labelText: 'Repair team'),
                items: RoadWorkItem.teams
                    .map((team) =>
                        DropdownMenuItem(value: team, child: Text(team)))
                    .toList(),
                onChanged: (value) => setState(() => _team = value)),
            const SizedBox(height: 14),
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('Target date'),
                subtitle: Text(shortDate(_date)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: () async {
                  final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 180)));
                  if (picked != null) setState(() => _date = picked);
                })
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: _team == null
                    ? null
                    : () => Navigator.pop(context, (team: _team!, date: _date)),
                child: const Text('Assign'))
          ]);
}

class _AssignmentSummary extends StatelessWidget {
  const _AssignmentSummary({required this.item});
  final RoadWorkItem item;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
          leading: Icon(
              item.delayed ? Icons.warning_amber : Icons.handyman_outlined,
              color: item.delayed ? Colors.red.shade800 : AppTheme.graphite),
          title: Text(item.issue,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${item.team ?? 'No team'} • Due ${shortDate(item.targetDate)}${item.delayed ? ' • DELAYED' : ''}'),
          trailing: _StatusPill(item.status)));
}

class _CrewWorkspace extends StatefulWidget {
  const _CrewWorkspace({super.key, required this.refresh});
  final VoidCallback refresh;

  @override
  State<_CrewWorkspace> createState() => _CrewWorkspaceState();
}

class _CrewWorkspaceState extends State<_CrewWorkspace> {
  String _activeTeam = RepairTeamRecord.records.first.name;

  @override
  Widget build(BuildContext context) {
    final openTasks = RoadWorkItem.items
        .where((i) =>
            i.team == _activeTeam &&
            (i.status == 'Assigned' || i.status == 'In Progress'))
        .toList();
    final completedTasks = RoadWorkItem.items
        .where((i) => i.team == _activeTeam && i.status == 'Completed')
        .toList();
    final active = openTasks.where((i) => i.status == 'In Progress').length;

    return _WorkspaceFrame(
      title: 'Repair team tasks',
      subtitle:
          'Scoped strictly to $_activeTeam — only your team\'s assignments are shown.',
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.groups_outlined, size: 20),
                const SizedBox(width: 10),
                const Text(
                  'My team:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _activeTeam,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final team in RepairTeamRecord.records)
                      DropdownMenuItem(
                        value: team.name,
                        child: Text(team.name),
                      ),
                  ],
                  onChanged: (next) {
                    if (next != null) setState(() => _activeTeam = next);
                  },
                ),
              ],
            ),
          ),
        ),
        _StatsRow(values: [
          (
            label: 'Assigned',
            value:
                '${openTasks.where((i) => i.status == 'Assigned').length}',
            icon: Icons.assignment_outlined
          ),
          (
            label: 'In progress',
            value: '$active',
            icon: Icons.construction_outlined
          ),
          (
            label: 'Delayed',
            value: '${openTasks.where((i) => i.delayed).length}',
            icon: Icons.event_busy_outlined
          ),
          (
            label: 'Completed',
            value: '${completedTasks.length}',
            icon: Icons.check_circle_outline
          ),
        ]),
        const SizedBox(height: 20),
        for (final task in openTasks)
          _CrewTaskCard(item: task, onChanged: widget.refresh),
        if (openTasks.isEmpty)
          _EmptyMessage(
            icon: Icons.task_alt,
            text: 'No open tasks are assigned to $_activeTeam.',
          ),
        if (completedTasks.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            'Completed by $_activeTeam',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final done in completedTasks) _AssignmentSummary(item: done),
        ],
      ],
    );
  }
}

class _CrewTaskCard extends StatelessWidget {
  const _CrewTaskCard({required this.item, required this.onChanged});
  final RoadWorkItem item;
  final VoidCallback onChanged;

  void _showSiteDetails(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ReportDetailsPage(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(item.issue,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800))),
              _StatusPill(item.status)
            ]),
            const SizedBox(height: 4),
            Text('${item.road} • ${item.area} • ${item.id}'),
            const SizedBox(height: 10),
            Wrap(spacing: 15, runSpacing: 7, children: [
              Text('Priority ${item.score.toStringAsFixed(1)}'),
              Text('Target ${shortDate(item.targetDate)}'),
              if (item.delayed)
                const Text('Past target date',
                    style: TextStyle(
                        color: Colors.red, fontWeight: FontWeight.w700))
            ]),
            if (item.notes.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Text('Update: ${item.notes}')),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showSiteDetails(context),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Site & photo'),
                ),
                FilledButton.icon(
                  onPressed: () => _update(context),
                  icon: Icon(item.status == 'Assigned'
                      ? Icons.play_arrow
                      : Icons.check),
                  label: Text(item.status == 'Assigned'
                      ? 'Start work'
                      : 'Mark complete'),
                ),
              ],
            ),
          ])));

  void _update(BuildContext context) {
    final controller = TextEditingController();
    final completing = item.status == 'In Progress';
    showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(completing ? 'Complete repair' : 'Start repair'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: controller,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'Work notes',
                          hintText: 'Add a short field update')),
                  if (completing)
                    Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: OutlinedButton.icon(
                            onPressed: () => ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(
                                    content:
                                        Text('Sample proof photo attached.'))),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Attach proof photo')))
                ]),
                actions: [
                  TextButton(
                      onPressed: () {
                        controller.dispose();
                        Navigator.pop(context);
                      },
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () {
                        item.status = completing ? 'Completed' : 'In Progress';
                        item.notes = controller.text.trim();
                        controller.dispose();
                        Navigator.pop(context);
                        onChanged();
                      },
                      child: Text(completing ? 'Complete task' : 'Start task'))
                ]));
  }
}

class _PlannerWorkspace extends StatefulWidget {
  const _PlannerWorkspace({super.key});

  @override
  State<_PlannerWorkspace> createState() => _PlannerWorkspaceState();
}

class _PlannerWorkspaceState extends State<_PlannerWorkspace> {
  String _selectedArea = 'All';

  @override
  Widget build(BuildContext context) {
    final allAreas = RoadWorkItem.items.map((i) => i.area).toSet().toList()
      ..sort();
    final scoped = _selectedArea == 'All'
        ? RoadWorkItem.items
        : RoadWorkItem.items.where((i) => i.area == _selectedArea).toList();

    final total = scoped.length;
    final open = scoped
        .where((i) =>
            i.status != 'Completed' &&
            i.status != 'Rejected' &&
            i.status != 'Duplicate')
        .length;
    final completed = scoped.where((i) => i.status == 'Completed').length;
    final delayed = scoped.where((i) => i.delayed).length;
    final completionRate = total == 0 ? 0 : ((completed / total) * 100).round();

    final severities = ['Critical', 'High', 'Medium', 'Low'];
    final hotspots = scoped
        .where((i) => i.status != 'Completed' && i.score >= 70)
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return _WorkspaceFrame(
      title: 'Area maintenance',
      subtitle:
          'Read-only analytics: defect volume, severity mix, priority hotspots, and team capacity.',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All Areas'),
              selected: _selectedArea == 'All',
              onSelected: (_) => setState(() => _selectedArea = 'All'),
            ),
            for (final area in allAreas)
              ChoiceChip(
                label: Text(area),
                selected: _selectedArea == area,
                onSelected: (_) => setState(() => _selectedArea = area),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _StatsRow(values: [
          (
            label: 'Total reports',
            value: '$total',
            icon: Icons.insert_chart_outlined
          ),
          (label: 'Open', value: '$open', icon: Icons.pending_actions),
          (
            label: 'Completed ($completionRate%)',
            value: '$completed',
            icon: Icons.task_alt
          ),
          (
            label: 'Delayed',
            value: '$delayed',
            icon: Icons.event_busy_outlined
          ),
        ]),
        const SizedBox(height: 22),
        Text(
          'Live defect map',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 360,
            child: OsmReportsOverviewMap(
              reports: [
                for (final item in scoped)
                  CitizenReport(
                    id: item.id,
                    title: item.issue,
                    area: item.area,
                    road: item.road,
                    severity: item.severity,
                    status: item.status == 'Pending Review'
                        ? 'Submitted'
                        : item.status,
                    date: item.reported,
                    description: item.description ?? '',
                    category: item.category ?? 'Pothole',
                    latitude: item.latitude,
                    longitude: item.longitude,
                  ),
              ],
              onReportTap: (tapped) {
                final match = scoped.where((i) => i.id == tapped.id).firstOrNull;
                if (match != null) {
                  _showReportDetails(context, match);
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Severity distribution',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final sev in severities)
                  Chip(
                    avatar: _SeverityBadge(sev),
                    label: Text(
                      '${scoped.where((i) => i.severity == sev).length} $sev',
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Reports by area',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                for (final area in allAreas)
                  _AreaBar(
                    area: area,
                    count: RoadWorkItem.items
                        .where((i) => i.area == area)
                        .length,
                    max: RoadWorkItem.items.length,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Priority hotspots',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (hotspots.isEmpty)
          const _EmptyMessage(
            icon: Icons.check_circle_outline,
            text: 'No open high-priority hotspots in this selection.',
          )
        else
          for (final item in hotspots)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(
                  '${item.area} • ${item.road}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${item.issue} • ${item.severity} • Tap for details'),
                trailing: _ScoreBadge(item.score),
                onTap: () => _showReportDetails(context, item),
              ),
            ),
        const SizedBox(height: 18),
        Text(
          'Team performance & capacity',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final team in RepairTeamRecord.records)
          Builder(
            builder: (context) {
              final teamItems =
                  scoped.where((i) => i.team == team.name).toList();
              final openCount =
                  teamItems.where((i) => i.status != 'Completed').length;
              final delayedCount = teamItems.where((i) => i.delayed).length;
              final doneCount =
                  teamItems.where((i) => i.status == 'Completed').length;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(
                    team.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Open: $openCount • Delayed: $delayedCount • Completed: $doneCount',
                  ),
                  trailing: Chip(
                    label: Text(team.isActive ? 'Active' : 'Inactive'),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  void _showReportDetails(BuildContext context, RoadWorkItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ReportDetailsPage(item: item),
      ),
    );
  }
}

class _ReportDetailsPage extends StatelessWidget {
  const _ReportDetailsPage({required this.item});
  final RoadWorkItem item;

  @override
  Widget build(BuildContext context) {
    final hasCoords = item.latitude != null && item.longitude != null;
    final coords = hasCoords ? LatLng(item.latitude!, item.longitude!) : null;
    final photo = item.photoPath;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        title: Text('${item.id} • Report details'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          width < 600 ? 16 : 36,
          20,
          width < 600 ? 16 : 36,
          36,
        ),
        children: [
          Text(
            item.issue,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusPill(item.status),
              _SeverityBadge(item.severity),
              Chip(label: Text(item.category ?? 'Pothole')),
              Chip(label: Text('Priority ${item.score.toStringAsFixed(1)}')),
              Chip(label: Text('Safety ${item.safetyRisk}/5')),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Reported ${shortDate(item.reported)} by ${item.reporterName ?? 'Citizen'} • ${item.confirmations ?? 1} report(s)',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (item.team != null) ...[
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.construction_outlined),
                title: Text(
                  'Assigned to ${item.team}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Target date: ${shortDate(item.targetDate)}'),
                trailing: item.delayed
                    ? const Chip(
                        label: Text(
                          'Delayed',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'Damage Photo',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (photo != null && photo.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: photo.startsWith('http')
                  ? Image.network(
                      photo,
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Image.asset(
                      photo,
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
            )
          else
            Container(
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(child: Text('No damage photo attached')),
            ),
          const SizedBox(height: 20),
          Text(
            'Location',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${item.road} • ${item.area}'
            '${hasCoords ? ' (${item.latitude!.toStringAsFixed(4)}, ${item.longitude!.toStringAsFixed(4)})' : ''}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (coords != null) ...[
            const SizedBox(height: 10),
            OsmPinPickerMap(
              selectedLocation: coords,
              focusCenter: coords,
              height: 280,
              onLocationSelected: (_) {},
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Description',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                item.description ??
                    'Reported road surface damage causing traffic slowdown and hazard for commuters.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaBar extends StatelessWidget {
  const _AreaBar({required this.area, required this.count, required this.max});
  final String area;
  final int count;
  final int max;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(children: [
        SizedBox(
            width: 74,
            child: Text(area,
                style: const TextStyle(fontWeight: FontWeight.w700))),
        Expanded(
            child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                    value: count / max,
                    minHeight: 14,
                    backgroundColor: AppTheme.stone,
                    color: AppTheme.graphite))),
        const SizedBox(width: 12),
        SizedBox(
            width: 22,
            child: Text('$count',
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w800)))
      ]));
}

class _SeverityBadge extends StatelessWidget {
  const _SeverityBadge(this.severity);
  final String severity;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
          color: workSeverityColor(severity).withValues(alpha: .13),
          borderRadius: BorderRadius.circular(20)),
      child: Text(severity,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: workSeverityColor(severity),
              fontWeight: FontWeight.w800)));
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.status);
  final String status;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
          color: workStatusColor(status).withValues(alpha: .13),
          borderRadius: BorderRadius.circular(20)),
      child: Text(status,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: workStatusColor(status), fontWeight: FontWeight.w800)));
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge(this.score);
  final double score;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
          color: AppTheme.lime, borderRadius: BorderRadius.circular(10)),
      child: Text(score.toStringAsFixed(1),
          style: const TextStyle(fontWeight: FontWeight.w800)));
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.all(28),
      child: Column(children: [
        Icon(icon, size: 34),
        const SizedBox(height: 9),
        Text(text, textAlign: TextAlign.center)
      ]));
}
