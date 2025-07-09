import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lori/app/core/service_locator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:lori/app/presentation/app.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables (optional in dev)
  try {
    await dotenv.load(fileName: '.env');
    // Print the API key (first few chars only for security)
    final apiKey = dotenv.env['PLACES_API_KEY'] ?? 'not found';
    if (apiKey != 'not found') {
      final previewLength = apiKey.length > 4 ? 4 : apiKey.length;
      debugPrint('dotenv: .env loaded successfully. API key starts with: ${apiKey.substring(0, previewLength)}...');
    } else {
      debugPrint('dotenv: .env loaded but PLACES_API_KEY not found!');
    }
  } catch (e) {
    // .env may be absent in CI or fresh clone; log and continue.
    debugPrint('dotenv: .env file not found – continuing without it. Error: $e');
  }

  // Initialize Supabase
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];

  if (supabaseUrl != null && supabaseAnonKey != null) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
    debugPrint('Supabase initialized successfully.');
  } else {
    debugPrint('Supabase credentials not found in .env file. Supabase not initialized.');
  }
  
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
        ChangeNotifierProvider<FavouritePlaceProvider>(
          create: (_) => serviceLocator.favouritePlaceProvider,
        ),
      ],
      child: const LoriApp(),
    ),
  );
}
