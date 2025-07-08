import 'package:flutter/material.dart';
import 'package:lori/app/presentation/core/theme/app_theme.dart';
import 'package:lori/app/presentation/features/auth/auth_gate.dart';

class LoriApp extends StatelessWidget {
  const LoriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lori',
      theme: AppTheme.darkTheme,
      home: const AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}
