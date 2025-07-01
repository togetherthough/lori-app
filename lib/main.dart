import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lori/app/core/service_locator.dart';
import 'package:lori/app/presentation/app.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  
  // Initialize service locator
  final serviceLocator = ServiceLocator();
  await serviceLocator.initialize();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => serviceLocator.authProvider,
        ),
        ChangeNotifierProvider<ReportProvider>(
          create: (_) => serviceLocator.reportProvider,
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => serviceLocator.settingsProvider,
        ),
        ChangeNotifierProvider<LocationProvider>(
          create: (_) => serviceLocator.locationProvider,
        ),
      ],
      child: const LoriApp(),
    ),
  );
}
