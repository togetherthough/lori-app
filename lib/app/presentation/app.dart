import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lori/app/presentation/core/theme/app_theme.dart';
import 'package:lori/app/presentation/features/auth/auth_gate.dart';
import 'package:lori/app/presentation/features/home/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoriApp extends StatefulWidget {
  const LoriApp({super.key});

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
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const AuthGate(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
      ],
      redirect: (context, state) {
        final session = Supabase.instance.client.auth.currentSession;
        final isLoggedIn = session != null;

        // If user is on the login page but is already logged in, redirect to home.
        if (!isLoggedIn && state.matchedLocation != '/') {
          return '/';
        }

        // If user is logged in and is trying to access the login page, redirect to home.
        if (isLoggedIn && state.matchedLocation == '/') {
          return '/home';
        }

        return null; // No redirect needed
      },
    );

    return MaterialApp.router(
      title: 'Lori',
      theme: AppTheme.darkTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
