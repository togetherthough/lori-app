import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lori/app/presentation/core/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoriApp extends StatefulWidget {
  final GoRouter router;

  const LoriApp({super.key, required this.router});

  @override
  State<LoriApp> createState() => _LoriAppState();
}

class _LoriAppState extends State<LoriApp> {
  late final StreamSubscription<AuthState> _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      // This listener will trigger a rebuild when the auth state changes.
      // The router's redirect logic will handle navigation.
    });
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Lori',
      theme: AppTheme.darkTheme,
      routerConfig: widget.router,
      debugShowCheckedModeBanner: false,
    );
  }
}
