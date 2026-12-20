import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../app/theme.dart';
import '../citizen/citizen_data.dart';

/// OpenFreeMap Liberty style backed by OpenStreetMap vector data (no API key).
const String kOsmStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Default camera center: Islamabad, Pakistan.
const LatLng kIslamabadCenter = LatLng(33.6844, 73.0479);

bool get _isWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Interactive MapLibre + OpenStreetMap pin picker for reporting road damage.
class OsmPinPickerMap extends StatefulWidget {
  const OsmPinPickerMap({
    super.key,
    required this.selectedLocation,
    required this.focusCenter,
    required this.onLocationSelected,
    this.height = 240,
  });

  final LatLng? selectedLocation;
  final LatLng focusCenter;
  final ValueChanged<LatLng> onLocationSelected;
  final double height;

  @override
  State<OsmPinPickerMap> createState() => _OsmPinPickerMapState();
}

class _OsmPinPickerMapState extends State<OsmPinPickerMap> {
  MapLibreMapController? _controller;
  Circle? _pinCircle;
  bool _styleReady = false;

  @override
  void didUpdateWidget(covariant OsmPinPickerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusCenter != oldWidget.focusCenter && _controller != null) {
      _controller!.animateCamera(
        CameraUpdate.newLatLngZoom(widget.focusCenter, 14.2),
      );
    }
    if (widget.selectedLocation != oldWidget.selectedLocation && _styleReady) {
      _syncPinCircle();
    }
  }

  Future<void> _syncPinCircle() async {
    final controller = _controller;
    if (controller == null || !_styleReady) return;
    final loc = widget.selectedLocation;
    if (loc == null) return;

    if (_pinCircle == null) {
      _pinCircle = await controller.addCircle(
        CircleOptions(
          geometry: loc,
          circleRadius: 10,
          circleColor: '#F2B705',
          circleStrokeColor: '#1E201D',
          circleStrokeWidth: 3,
        ),
      );
    } else {
      await controller.updateCircle(
        _pinCircle!,
        CircleOptions(geometry: loc),
      );
    }
  }

  void _handleTap(Point<double> _, LatLng coords) {
    widget.onLocationSelected(coords);
  }

  @override
  Widget build(BuildContext context) {
    if (_isWidgetTest) {
      return _TestMapPlaceholder(
        height: widget.height,
        label: widget.selectedLocation == null
            ? 'Map preview'
            : 'Pinned ${widget.selectedLocation!.latitude.toStringAsFixed(4)}, '
                '${widget.selectedLocation!.longitude.toStringAsFixed(4)}',
        onTap: () => widget.onLocationSelected(widget.focusCenter),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MapLibreMap(
              initialCameraPosition: CameraPosition(
                target: widget.selectedLocation ?? widget.focusCenter,
                zoom: widget.selectedLocation != null ? 15.0 : 12.6,
              ),
              styleString: kOsmStyleUrl,
              myLocationEnabled: false,
              compassEnabled: true,
              attributionEnabled: false,
              onMapCreated: (controller) {
                _controller = controller;
              },
              onStyleLoadedCallback: () {
                _styleReady = true;
                _syncPinCircle();
              },
              onMapClick: _handleTap,
            ),
            Positioned(
              top: 10,
              left: 10,
              child: _MapBadge(
                text: widget.selectedLocation == null
                    ? 'Tap map to drop pin'
                    : '${widget.selectedLocation!.latitude.toStringAsFixed(5)}, '
                        '${widget.selectedLocation!.longitude.toStringAsFixed(5)}',
              ),
            ),
            Positioned(
              right: 10,
              bottom: 28,
              child: IconButton.filled(
                tooltip: 'Center on selected area',
                onPressed: () {
                  _controller?.animateCamera(
                    CameraUpdate.newLatLngZoom(widget.focusCenter, 14.5),
                  );
                  widget.onLocationSelected(widget.focusCenter);
                },
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF2B705),
                  foregroundColor: AppTheme.graphite,
                ),
                icon: const Icon(Icons.my_location),
              ),
            ),
            const Positioned(
              left: 8,
              bottom: 6,
              child: _OsmAttribution(),
            ),
          ],
        ),
      ),
    );
  }
}

enum _FilterMode { category, severity, status }

class _FilterChipDef {
  const _FilterChipDef({
    required this.value,
    required this.label,
    this.icon,
    this.color,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color? color;
}

const _categoryChips = <_FilterChipDef>[
  _FilterChipDef(value: 'All', label: 'All'),
  _FilterChipDef(
    value: 'Pothole',
    label: 'Pothole',
    icon: Icons.add_road,
    color: Color(0xFFDF6D14),
  ),
  _FilterChipDef(
    value: 'Crack',
    label: 'Crack',
    icon: Icons.broken_image_outlined,
    color: Color(0xFF8D6E63),
  ),
  _FilterChipDef(
    value: 'Broken Edge',
    label: 'Broken Edge',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFD84315),
  ),
  _FilterChipDef(
    value: 'Flooding',
    label: 'Flooding',
    icon: Icons.water_drop,
    color: Color(0xFF1E88E5),
  ),
  _FilterChipDef(
    value: 'Signage',
    label: 'Signage',
    icon: Icons.traffic,
    color: Color(0xFF7B1FA2),
  ),
];

const _severityChips = <_FilterChipDef>[
  _FilterChipDef(value: 'All', label: 'All'),
  _FilterChipDef(
    value: 'Critical',
    label: 'Critical',
    icon: Icons.priority_high,
    color: Color(0xFFC62828),
  ),
  _FilterChipDef(
    value: 'High',
    label: 'High',
    icon: Icons.arrow_upward,
    color: Color(0xFFEF6C00),
  ),
  _FilterChipDef(
    value: 'Medium',
    label: 'Medium',
    icon: Icons.remove,
    color: Color(0xFFF9A825),
  ),
  _FilterChipDef(
    value: 'Low',
    label: 'Low',
    icon: Icons.arrow_downward,
    color: Color(0xFF1565C0),
  ),
];

const _statusChips = <_FilterChipDef>[
  _FilterChipDef(value: 'All', label: 'All'),
  _FilterChipDef(
    value: 'Submitted',
    label: 'Submitted',
    icon: Icons.mark_email_unread_outlined,
    color: Color(0xFF756C5B),
  ),
  _FilterChipDef(
    value: 'Verified',
    label: 'Verified',
    icon: Icons.verified_outlined,
    color: Color(0xFF655C8A),
  ),
  _FilterChipDef(
    value: 'In Progress',
    label: 'In Progress',
    icon: Icons.construction,
    color: Color(0xFF315F8C),
  ),
  _FilterChipDef(
    value: 'Completed',
    label: 'Completed',
    icon: Icons.check_circle_outline,
    color: Color(0xFF36724A),
  ),
];

/// Live OpenStreetMap overview with search, category/severity/status filters, and icon markers.
class OsmReportsOverviewMap extends StatefulWidget {
  const OsmReportsOverviewMap({
    super.key,
    required this.reports,
    required this.onReportTap,
  });

  final List<CitizenReport> reports;
  final ValueChanged<CitizenReport> onReportTap;

  @override
  State<OsmReportsOverviewMap> createState() => _OsmReportsOverviewMapState();
}

class _OsmReportsOverviewMapState extends State<OsmReportsOverviewMap> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, CitizenReport> _symbolToReport = {};
  final Set<String> _registeredImages = {};

  MapLibreMapController? _controller;
  bool _styleReady = false;
  String _query = '';
  _FilterMode _mode = _FilterMode.category;
  String _selectedFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant OsmReportsOverviewMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleReady && oldWidget.reports != widget.reports) {
      _renderMarkers();
    }
  }

  List<CitizenReport> get _filteredReports {
    final q = _query.trim().toLowerCase();
    return widget.reports.where((r) {
      if (r.latitude == null || r.longitude == null) return false;
      if (_selectedFilter != 'All') {
        final match = switch (_mode) {
          _FilterMode.category => r.category == _selectedFilter,
          _FilterMode.severity => r.severity == _selectedFilter,
          _FilterMode.status => r.status == _selectedFilter,
        };
        if (!match) return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${r.id} ${r.title} ${r.area} ${r.road} ${r.category} ${r.severity}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _ensureMarkerImages(MapLibreMapController controller) async {
    for (final chip in _categoryChips) {
      if (chip.icon == null || chip.color == null) continue;
      final key = 'marker_${chip.value}';
      if (_registeredImages.contains(key)) continue;
      final bytes = await _buildMarkerPng(chip.icon!, chip.color!);
      await controller.addImage(key, bytes);
      _registeredImages.add(key);
    }
  }

  Future<Uint8List> _buildMarkerPng(IconData icon, Color fillColor) async {
    const size = 84.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(const Offset(size / 2, size / 2 + 2), 34, shadowPaint);

    final borderPaint = Paint()..color = Colors.white;
    canvas.drawCircle(const Offset(size / 2, size / 2), 35, borderPaint);

    final fillPaint = Paint()..color = fillColor;
    canvas.drawCircle(const Offset(size / 2, size / 2), 30, fillPaint);

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: 32,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: Colors.white,
        ),
      ),
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        (size - textPainter.width) / 2,
        (size - textPainter.height) / 2,
      ),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _renderMarkers() async {
    final controller = _controller;
    if (controller == null || !_styleReady) return;

    await _ensureMarkerImages(controller);
    await controller.clearSymbols();
    _symbolToReport.clear();

    for (final report in _filteredReports) {
      final iconKey = _registeredImages.contains('marker_${report.category}')
          ? 'marker_${report.category}'
          : 'marker_Pothole';

      final symbol = await controller.addSymbol(
        SymbolOptions(
          geometry: LatLng(report.latitude!, report.longitude!),
          iconImage: iconKey,
          iconSize: 0.56,
        ),
      );
      _symbolToReport[symbol.id] = report;
    }
  }

  void _onSearchSubmitted(String value) {
    final q = value.trim().toLowerCase();
    if (q.isEmpty) return;

    for (final entry in islamabadAreaCenters.entries) {
      if (entry.key.toLowerCase().contains(q)) {
        _controller?.animateCamera(
          CameraUpdate.newLatLngZoom(entry.value, 14.0),
        );
        return;
      }
    }

    final first = _filteredReports.firstOrNull;
    if (first != null && first.latitude != null && first.longitude != null) {
      _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(first.latitude!, first.longitude!),
          14.5,
        ),
      );
    }
  }

  List<_FilterChipDef> get _activeChips => switch (_mode) {
        _FilterMode.category => _categoryChips,
        _FilterMode.severity => _severityChips,
        _FilterMode.status => _statusChips,
      };

  @override
  Widget build(BuildContext context) {
    final visible = _filteredReports;

    if (_isWidgetTest) {
      return _TestMapPlaceholder(
        height: 360,
        label: 'Live OSM map (${visible.length} reports)',
        onTap: () {},
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        MapLibreMap(
          initialCameraPosition: const CameraPosition(
            target: kIslamabadCenter,
            zoom: 12.2,
          ),
          styleString: kOsmStyleUrl,
          compassEnabled: true,
          attributionEnabled: false,
          onMapCreated: (controller) {
            _controller = controller;
            controller.onSymbolTapped.add((symbol) {
              final report = _symbolToReport[symbol.id];
              if (report != null) widget.onReportTap(report);
            });
          },
          onStyleLoadedCallback: () {
            _styleReady = true;
            _renderMarkers();
          },
        ),
        Positioned(
          top: 10,
          left: 12,
          right: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Floating Search Bar
              Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(28),
                color: Colors.white,
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() => _query = value);
                    _renderMarkers();
                  },
                  onSubmitted: _onSearchSubmitted,
                  decoration: InputDecoration(
                    hintText: 'Search Islamabad road, sector, or ID...',
                    prefixIcon: const Icon(Icons.search, size: 22),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                              _renderMarkers();
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Filter Mode Segmented Pill (Category | Severity | Status)
              Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(24),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ModePill(
                        label: 'Category',
                        selected: _mode == _FilterMode.category,
                        onTap: () {
                          setState(() {
                            _mode = _FilterMode.category;
                            _selectedFilter = 'All';
                          });
                          _renderMarkers();
                        },
                      ),
                      _ModePill(
                        label: 'Severity',
                        selected: _mode == _FilterMode.severity,
                        onTap: () {
                          setState(() {
                            _mode = _FilterMode.severity;
                            _selectedFilter = 'All';
                          });
                          _renderMarkers();
                        },
                      ),
                      _ModePill(
                        label: 'Status',
                        selected: _mode == _FilterMode.status,
                        onTap: () {
                          setState(() {
                            _mode = _FilterMode.status;
                            _selectedFilter = 'All';
                          });
                          _renderMarkers();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Horizontal Scrollable Icon Chips
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _activeChips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final chip = _activeChips[index];
                    final selected = _selectedFilter == chip.value;
                    return Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(22),
                      color: selected ? const Color(0xFF1B2430) : Colors.white,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          setState(() => _selectedFilter = chip.value);
                          _renderMarkers();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (chip.icon != null) ...[
                                Icon(
                                  chip.icon,
                                  size: 16,
                                  color: selected
                                      ? Colors.white
                                      : (chip.color ?? AppTheme.graphite),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                chip.label,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppTheme.graphite,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 12,
          bottom: 108,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .12),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Text(
              '${visible.length} ${visible.length == 1 ? 'defect' : 'defects'} shown',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 102,
          child: FloatingActionButton.small(
            heroTag: 'recenter-osm',
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.graphite,
            tooltip: 'Center on Islamabad',
            onPressed: () {
              _controller?.animateCamera(
                CameraUpdate.newLatLngZoom(kIslamabadCenter, 12.2),
              );
            },
            child: const Icon(Icons.my_location),
          ),
        ),
        const Positioned(
          left: 10,
          bottom: 92,
          child: _OsmAttribution(),
        ),
      ],
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1B2430) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF5D636A),
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _MapBadge extends StatelessWidget {
  const _MapBadge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.graphite.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on, color: AppTheme.lime, size: 15),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OsmAttribution extends StatelessWidget {
  const _OsmAttribution();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .85),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        '© OpenStreetMap contributors',
        style: TextStyle(fontSize: 10, color: AppTheme.graphite),
      ),
    );
  }
}

class _TestMapPlaceholder extends StatelessWidget {
  const _TestMapPlaceholder({
    required this.height,
    required this.label,
    required this.onTap,
  });

  final double height;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Material(
        color: const Color(0xFFE3E0D6),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Center(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
        ),
      ),
    );
  }
}
