import 'package:flutter/material.dart';
import 'package:lori/app/presentation/features/auth/login_screen.dart';
import 'package:lori/app/presentation/features/home/home_screen.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (authProvider.user != null) {
          return const HomeScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}
