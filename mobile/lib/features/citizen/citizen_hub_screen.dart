import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/network/rdrps_live_service.dart';
import '../community/community_screen.dart';
import '../map/osm_map_widget.dart';
import '../profile/profile_screen.dart';
import 'citizen_data.dart';
import 'my_reports_screen.dart';
import 'report_details_screen.dart';
import 'report_wizard_screen.dart';

class CitizenHubScreen extends StatefulWidget {
  const CitizenHubScreen({
    super.key,
    this.workspaceNames = const [],
    this.onSelectWorkspace,
    this.onSignOut,
  });

  final List<String> workspaceNames;
  final ValueChanged<String>? onSelectWorkspace;
  final VoidCallback? onSignOut;

  @override
  State<CitizenHubScreen> createState() => _CitizenHubScreenState();
}

class _CitizenHubScreenState extends State<CitizenHubScreen> {
  // 0: Home, 1: Map, 2: Community, 3: Profile (center '+' opens ReportWizardScreen)
  int _tab = 0;
  bool _showTip = true;

  @override
  void initState() {
    super.initState();
    _syncLiveReports();
  }

  Future<void> _syncLiveReports() async {
    final live = await RdrpsLiveService.fetchLiveReports();
    if (live != null && live.isNotEmpty && mounted) {
      setState(() {
        CitizenReport.samples = live;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_tab) {
      0 => _HomeFeed(
          showTip: _showTip,
          onDismissTip: () => setState(() => _showTip = false),
          onNewReport: _newReport,
          onSeeAll: _openAllReports,
          onOpenReport: _openReportDetails,
          onOpenProfile: () => setState(() => _tab = 3),
        ),
      1 => OsmReportsOverviewMap(
          reports: CitizenReport.samples,
          onReportTap: _showReportPreview,
        ),
      2 => const CommunityScreen(),
      _ => ProfileScreen(
          onReportChanged: () => setState(() {}),
          workspaceNames: widget.workspaceNames,
          onSelectWorkspace: widget.onSelectWorkspace,
          onSignOut: widget.onSignOut,
        ),
    };

    return Scaffold(
      backgroundColor: AppTheme.stone,
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: SafeArea(bottom: false, child: page)),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: _FloatingPillNavBar(
                    selectedTab: _tab,
                    onSelectTab: (index) => setState(() => _tab = index),
                    onPlusTap: _newReport,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _newReport() async {
    final created = await Navigator.of(context).push<CitizenReport>(
      MaterialPageRoute(builder: (_) => const ReportWizardScreen()),
    );
    if (created != null && mounted) {
      setState(() => _tab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report ${created.id} saved and pinned on map.')),
      );
    }
  }

  void _openAllReports() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('My reports')),
          body: MyReportsScreen(onReportChanged: () => setState(() {})),
        ),
      ),
    );
  }

  Future<void> _openReportDetails(CitizenReport report) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ReportDetailsScreen(report: report)),
    );
    if (mounted) setState(() {});
  }

  void _showReportPreview(CitizenReport report) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                report.id,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppTheme.graphite.withValues(alpha: .65),
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                report.title,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text('${report.area} • ${report.road}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text('Severity: ${report.severity}')),
                  Chip(label: Text(report.status)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _openReportDetails(report);
                  },
                  child: const Text('Open report details'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingPillNavBar extends StatelessWidget {
  const _FloatingPillNavBar({
    required this.selectedTab,
    required this.onSelectTab,
    required this.onPlusTap,
  });

  final int selectedTab;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onPlusTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .12),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
                    label: 'Home',
                    selected: selectedTab == 0,
                    onTap: () => onSelectTab(0),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.location_on_outlined,
                    activeIcon: Icons.location_on,
                    label: 'Map',
                    selected: selectedTab == 1,
                    onTap: () => onSelectTab(1),
                  ),
                ),
                const SizedBox(width: 64),
                Expanded(
                  child: _NavItem(
                    icon: Icons.groups_outlined,
                    activeIcon: Icons.groups,
                    label: 'Community',
                    selected: selectedTab == 2,
                    onTap: () => onSelectTab(2),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.person_outline,
                    activeIcon: Icons.person,
                    label: 'Profile',
                    selected: selectedTab == 3,
                    onTap: () => onSelectTab(3),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: const Color(0xFFF2B705),
              shape: const CircleBorder(),
              elevation: 6,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPlusTap,
                child: const SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(
                    Icons.add,
                    color: AppTheme.graphite,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.graphite : const Color(0xFF7B7E78);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFeed extends StatelessWidget {
  const _HomeFeed({
    required this.showTip,
    required this.onDismissTip,
    required this.onNewReport,
    required this.onSeeAll,
    required this.onOpenReport,
    required this.onOpenProfile,
  });

  final bool showTip;
  final VoidCallback onDismissTip;
  final VoidCallback onNewReport;
  final VoidCallback onSeeAll;
  final ValueChanged<CitizenReport> onOpenReport;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final reports = CitizenReport.samples;
    return ListView(
      padding: const EdgeInsets.only(bottom: 108),
      children: [
        SizedBox(
          height: 300,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/branding/rdrps_hero.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.52),
                      Colors.black.withValues(alpha: 0.12),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _HeroCircleButton(
                          icon: Icons.person_outline_rounded,
                          tooltip: 'Profile',
                          onTap: onOpenProfile,
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(7),
                                  child: Image.asset(
                                    'assets/branding/rdrps_logo.png',
                                    width: 24,
                                    height: 24,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                const Text(
                                  'RaastaCare',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.4,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 68,
                              height: 3,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2B705),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                        _HeroCircleButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: RdrpsLiveService.isLiveConnected
                              ? 'Live DB Connected'
                              : 'All Reports',
                          showDot: RdrpsLiveService.isLiveConnected,
                          onTap: onSeeAll,
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        children: [
                          TextSpan(
                            text: 'Safer roads ',
                            style: TextStyle(color: Colors.white),
                          ),
                          TextSpan(
                            text: 'start here.',
                            style: TextStyle(color: Color(0xFFF2B705)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onNewReport,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF2B705),
                          foregroundColor: AppTheme.graphite,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: const Text(
                          'Report road damage',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showTip)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6D6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb,
                          color: Color(0xFFE5A900), size: 18),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Tip of the day',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                      ),
                      GestureDetector(
                        onTap: onDismissTip,
                        child: Text(
                          'Hide',
                          style: TextStyle(
                            color: AppTheme.graphite.withValues(alpha: .7),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Spot a pothole or broken manhole? Pin it on the map and attach a photo so crews can prioritize it faster.',
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Row(
            children: [
              const Icon(Icons.schedule, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recent Issues',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: onSeeAll,
                child: const Text('See all'),
              ),
            ],
          ),
        ),
        for (final report in reports)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Card(
              color: Colors.white,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onOpenReport(report),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9E6DC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.add_road,
                            color: AppTheme.graphite, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${report.area} • ${report.road}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.graphite.withValues(alpha: .7),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${report.status} • ${report.severity} severity',
                              style: TextStyle(
                                color: reportStatusColor(report.status),
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroCircleButton extends StatelessWidget {
  const _HeroCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.36),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 20),
                if (showDot)
                  Positioned(
                    top: 9,
                    right: 9,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.lime,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
