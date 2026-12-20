import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../../features/citizen/citizen_data.dart';

/// Live connectivity bridge for RDRPS (TypeScript API + Supabase Auth/REST).
class RdrpsLiveService {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://road-system.vercel.app/api/v1',
  );

  static const bool enableDemoMode = bool.fromEnvironment(
    'ENABLE_DEMO_MODE',
    defaultValue: true,
  );

  static const String demoEmail = String.fromEnvironment(
    'DEMO_EMAIL',
    defaultValue: '',
  );

  static const String demoPassword = String.fromEnvironment(
    'DEMO_PASSWORD',
    defaultValue: '',
  );

  static String? _cachedToken;
  static bool isLiveConnected = false;

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get hasDemoCredentials =>
      demoEmail.isNotEmpty && demoPassword.isNotEmpty;

  static bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  /// Signs in the demo citizen account against Supabase Auth to obtain a JWT
  /// when DEMO_EMAIL and DEMO_PASSWORD are supplied via --dart-define.
  static Future<String?> ensureDemoSession() async {
    if (_cachedToken != null) return _cachedToken;
    if (!hasSupabaseConfig || !hasDemoCredentials || _isWidgetTest) return null;

    try {
      final res = await http
          .post(
            Uri.parse('$supabaseUrl/auth/v1/token?grant_type=password'),
            headers: {
              'apikey': supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': demoEmail,
              'password': demoPassword,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _cachedToken = data['access_token'] as String?;
        return _cachedToken;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Fetches reports from the TypeScript backend or authenticated Supabase REST.
  /// Returns `null` when offline/in tests so local sample data stays active.
  static Future<List<CitizenReport>?> fetchLiveReports({String? accessToken}) async {
    if (_isWidgetTest) return null;

    final token = accessToken ?? await ensureDemoSession();

    if (token != null && token.isNotEmpty) {
      try {
        final res = await http
            .get(
              Uri.parse('$apiBaseUrl/reports?limit=50'),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(seconds: 3));

        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final items = (body['data'] as List?) ?? const [];
          isLiveConnected = true;
          return items
              .whereType<Map<String, dynamic>>()
              .map(_fromApiRow)
              .toList();
        }
      } catch (_) {
        // Fall through to direct Supabase REST.
      }
    }

    if (hasSupabaseConfig && token != null && token.isNotEmpty) {
      try {
        final uri = Uri.parse(
          '$supabaseUrl/rest/v1/road_reports?select=id,report_code,road_name,category,reporter_severity,verified_severity,status,description,created_at,areas(name)&order=created_at.desc&limit=50',
        );
        final res = await http.get(
          uri,
          headers: {
            'apikey': supabaseAnonKey,
            'Authorization': 'Bearer $token',
          },
        ).timeout(const Duration(seconds: 5));

        if (res.statusCode == 200) {
          final items = jsonDecode(res.body) as List;
          isLiveConnected = true;
          return items
              .whereType<Map<String, dynamic>>()
              .map(_fromApiRow)
              .toList();
        }
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  static CitizenReport _fromApiRow(Map<String, dynamic> row) {
    final areaObj = row['areas'];
    final areaName = areaObj is Map<String, dynamic>
        ? (areaObj['name'] as String? ?? 'Islamabad')
        : (row['area_name'] as String? ?? 'Islamabad');

    final fallbackCenter = islamabadAreaCenters[areaName];
    final lat = (row['lat'] as num?)?.toDouble() ?? fallbackCenter?.latitude;
    final lng = (row['lng'] as num?)?.toDouble() ?? fallbackCenter?.longitude;

    return CitizenReport(
      id: (row['report_code'] as String?) ?? (row['id'] as String? ?? 'RDR-LIVE'),
      title: _firstLine((row['description'] as String?) ?? 'Road damage report'),
      area: areaName,
      road: (row['road_name'] as String?) ?? 'Unknown road',
      severity: _titleCase(
        (row['verified_severity'] as String?) ??
            (row['reporter_severity'] as String?) ??
            'medium',
      ),
      status: _formatStatus((row['status'] as String?) ?? 'pending_review'),
      date: DateTime.tryParse((row['created_at'] as String?) ?? '') ??
          DateTime.now(),
      description: (row['description'] as String?) ?? '',
      category: _formatCategory((row['category'] as String?) ?? 'pothole'),
      latitude: lat,
      longitude: lng,
    );
  }

  static String _firstLine(String text) {
    final line = text.split('\n').first.trim();
    return line.length > 56 ? '${line.substring(0, 53)}...' : line;
  }

  static String _titleCase(String value) => switch (value.toLowerCase()) {
        'critical' => 'Critical',
        'high' => 'High',
        'medium' => 'Medium',
        _ => 'Low',
      };

  static String _formatStatus(String status) => switch (status) {
        'pending_review' => 'Submitted',
        'verified' => 'Verified',
        'assigned' || 'in_progress' => 'In Progress',
        'completed' => 'Completed',
        'rejected_duplicate' => 'Rejected',
        _ => 'Submitted',
      };

  static String _formatCategory(String category) => switch (category) {
        'pothole' => 'Pothole',
        'crack' => 'Crack',
        'broken_edge' => 'Broken Edge',
        'flooding' => 'Flooding',
        'signage' => 'Signage',
        _ => 'Other',
      };
}
