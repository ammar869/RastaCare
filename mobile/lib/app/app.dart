import 'package:flutter/material.dart';

import 'theme.dart';
import '../features/auth/auth_screen.dart';
import '../features/auth/auth_service.dart';
import '../features/dashboard/dashboard_screen.dart';

class RdrpsApp extends StatefulWidget {
  const RdrpsApp({super.key, this.skipAuth = false});

  final bool skipAuth;

  @override
  State<RdrpsApp> createState() => _RdrpsAppState();
}

class _RdrpsAppState extends State<RdrpsApp> {
  AuthSession? _session;

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = widget.skipAuth || _session != null;
    return MaterialApp(
      title: 'RaastaCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: isAuthenticated
          ? DashboardScreen(
              session: _session,
              onSignOut: () {
                AuthService.signOut();
                setState(() => _session = null);
              },
            )
          : AuthScreen(
              onAuthenticated: (session) => setState(() => _session = session),
            ),
    );
  }
}
