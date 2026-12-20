import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/network/rdrps_live_service.dart';

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.accessToken,
    this.isDemo = false,
  });

  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String accessToken;
  final bool isDemo;
}

class AuthResult {
  const AuthResult({this.session, this.error, this.infoMessage});

  final AuthSession? session;
  final String? error;
  final String? infoMessage;

  bool get isSuccess => session != null && error == null;
}

class AuthService {
  static AuthSession? currentSession;

  static Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    if (!RdrpsLiveService.hasSupabaseConfig) {
      return const AuthResult(
        error:
            'Supabase is not configured. Pass --dart-define=SUPABASE_URL=... and SUPABASE_ANON_KEY=... or use Demo Mode.',
      );
    }

    try {
      final res = await http
          .post(
            Uri.parse(
              '${RdrpsLiveService.supabaseUrl}/auth/v1/token?grant_type=password',
            ),
            headers: {
              'apikey': RdrpsLiveService.supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        final msg = (body['error_description'] ??
                body['msg'] ??
                body['message'] ??
                'Invalid email or password')
            .toString();
        return AuthResult(error: msg);
      }

      final accessToken = body['access_token'] as String? ?? '';
      final user = (body['user'] as Map<String, dynamic>?) ?? const {};
      final userId = user['id'] as String? ?? '';
      final userEmail = user['email'] as String? ?? email.trim();
      final userMeta =
          (user['user_metadata'] as Map<String, dynamic>?) ?? const {};

      final profile = await _fetchProfile(userId, accessToken);
      final session = AuthSession(
        userId: userId,
        email: userEmail,
        fullName: profile?['full_name'] as String? ??
            userMeta['full_name'] as String? ??
            userEmail,
        role: profile?['role'] as String? ?? 'citizen',
        accessToken: accessToken,
      );

      currentSession = session;
      return AuthResult(session: session);
    } catch (_) {
      return const AuthResult(
        error: 'Could not reach authentication server. Check your connection.',
      );
    }
  }

  static Future<AuthResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (!RdrpsLiveService.hasSupabaseConfig) {
      return const AuthResult(
        error:
            'Supabase is not configured. Pass --dart-define=SUPABASE_URL=... and SUPABASE_ANON_KEY=... or use Demo Mode.',
      );
    }

    try {
      final res = await http
          .post(
            Uri.parse('${RdrpsLiveService.supabaseUrl}/auth/v1/signup'),
            headers: {
              'apikey': RdrpsLiveService.supabaseAnonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'data': {
                'full_name': fullName.trim(),
              },
            }),
          )
          .timeout(const Duration(seconds: 10));

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200 && res.statusCode != 201) {
        final msg = (body['msg'] ??
                body['error_description'] ??
                body['message'] ??
                'Could not create account')
            .toString();
        return AuthResult(error: msg);
      }

      final accessToken = body['access_token'] as String?;
      final user = (body['user'] as Map<String, dynamic>?) ?? body;
      final userId = user['id'] as String? ?? '';

      if (accessToken == null || accessToken.isEmpty) {
        return const AuthResult(
          infoMessage:
              'Account created! Please check your email to confirm your address, then log in.',
        );
      }

      final session = AuthSession(
        userId: userId,
        email: email.trim(),
        fullName: fullName.trim(),
        role: 'citizen',
        accessToken: accessToken,
      );
      currentSession = session;
      return AuthResult(session: session);
    } catch (_) {
      return const AuthResult(
        error: 'Could not reach authentication server. Check your connection.',
      );
    }
  }

  static AuthSession enterDemoMode() {
    const session = AuthSession(
      userId: 'demo-user',
      email: 'demo@raastacare.local',
      fullName: 'Demo User',
      role: 'citizen',
      accessToken: '',
      isDemo: true,
    );
    currentSession = session;
    return session;
  }

  static void signOut() {
    currentSession = null;
  }

  static Future<Map<String, dynamic>?> _fetchProfile(
    String userId,
    String accessToken,
  ) async {
    if (userId.isEmpty || accessToken.isEmpty) return null;
    try {
      final res = await http
          .get(
            Uri.parse(
              '${RdrpsLiveService.supabaseUrl}/rest/v1/profiles?id=eq.$userId&select=full_name,role&limit=1',
            ),
            headers: {
              'apikey': RdrpsLiveService.supabaseAnonKey,
              'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        if (list.isNotEmpty && list.first is Map<String, dynamic>) {
          return list.first as Map<String, dynamic>;
        }
      }
    } catch (_) {
      // Fall back to default citizen metadata
    }
    return null;
  }
}
