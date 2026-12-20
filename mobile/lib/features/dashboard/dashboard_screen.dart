import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../citizen/citizen_hub_screen.dart';
import '../operations/operations_workspace.dart';

typedef _RoleDef = ({String key, String name, String subtitle, IconData icon});

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.session,
    this.onSignOut,
  });

  final AuthSession? session;
  final VoidCallback? onSignOut;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedRole = 0;

  static const _allRoles = <_RoleDef>[
    (
      key: 'citizen',
      name: 'Citizen',
      subtitle: 'Report and follow road issues',
      icon: Icons.person_outline,
    ),
    (
      key: 'admin',
      name: 'Admin',
      subtitle: 'Review and verify reports',
      icon: Icons.fact_check_outlined,
    ),
    (
      key: 'supervisor',
      name: 'Supervisor',
      subtitle: 'Dispatch repair work',
      icon: Icons.assignment_ind_outlined,
    ),
    (
      key: 'crew',
      name: 'Repair Team',
      subtitle: 'Track assigned field tasks',
      icon: Icons.construction_outlined,
    ),
    (
      key: 'planner',
      name: 'Planner',
      subtitle: 'Explore area maintenance',
      icon: Icons.insights_outlined,
    ),
  ];

  List<_RoleDef> get _visibleRoles {
    final session = widget.session;
    // Show all workspaces only in Demo Mode / tests.
    if (session == null || session.isDemo) {
      return _allRoles;
    }
    // Authenticated users see only their own respective role workspace.
    final match = _allRoles.where((r) => r.key == session.role).toList();
    return match.isNotEmpty ? match : [_allRoles.first];
  }

  @override
  void initState() {
    super.initState();
    _selectDefaultRole();
  }

  void _selectDefaultRole() {
    final session = widget.session;
    if (session == null || session.isDemo) {
      _selectedRole = 0;
      return;
    }
    final idx = _visibleRoles.indexWhere((r) => r.key == session.role);
    _selectedRole = idx >= 0 ? idx : 0;
  }

  @override
  Widget build(BuildContext context) {
    final roles = _visibleRoles;
    final safeIndex = _selectedRole.clamp(0, roles.length - 1);
    final role = roles[safeIndex];
    final compact = MediaQuery.sizeOf(context).width < 760;
    final showSwitcher = roles.length > 1;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (!compact && showSwitcher)
              NavigationRail(
                selectedIndex: safeIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedRole = index),
                labelType: NavigationRailLabelType.all,
                trailing: widget.onSignOut == null
                    ? null
                    : Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: IconButton(
                              tooltip: 'Sign out',
                              icon: const Icon(Icons.logout),
                              onPressed: widget.onSignOut,
                            ),
                          ),
                        ),
                      ),
                destinations: [
                  for (final item in roles)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.icon),
                      label: Text(item.name),
                    ),
                ],
              ),
            Expanded(
              child: role.key == 'citizen'
                  ? CitizenHubScreen(
                      workspaceNames: showSwitcher
                          ? roles
                              .where((r) => r.key != 'citizen')
                              .map((r) => r.name)
                              .toList()
                          : const [],
                      onSelectWorkspace: (name) {
                        final idx = roles.indexWhere((r) => r.name == name);
                        if (idx >= 0) {
                          setState(() => _selectedRole = idx);
                        }
                      },
                      onSignOut: widget.onSignOut,
                    )
                  : OperationsWorkspace(role: role.name),
            ),
          ],
        ),
      ),
      bottomNavigationBar: compact && showSwitcher && role.key != 'citizen'
          ? NavigationBar(
              selectedIndex: safeIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedRole = index),
              destinations: [
                for (final item in roles)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    label: item.name,
                  ),
              ],
            )
          : null,
    );
  }
}
