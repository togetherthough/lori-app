import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/presentation/core/theme/app_theme.dart';
import 'package:lori/app/presentation/routes/app_router.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';

class LoriApp extends StatelessWidget {
  const LoriApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    
    return MaterialApp(
      title: 'Lori',
      theme: AppTheme.darkTheme,
      initialRoute: authProvider.isAuthenticated ? AppRouter.homeRoute : AppRouter.loginRoute,
      onGenerateRoute: AppRouter.onGenerateRoute,
      debugShowCheckedModeBanner: false,
    );
  }
}
