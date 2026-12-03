import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lori/app/core/service_locator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:lori/app/presentation/app.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/notification_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lori/app/presentation/features/auth/auth_gate.dart';
import 'package:lori/app/presentation/features/home/home_screen.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FlutterAuthClientOptions, EmptyLocalStorage;

Future<void> main() async {
    WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: '.env');

  // Stop early with a readable message if .env hasn't been filled in.
  final missingKeys = _requiredEnvKeys.where((key) {
    final value = dotenv.env[key]?.trim() ?? '';
    return value.isEmpty || value.contains('your-') || value.contains('000000000000');
  }).toList();
  if (missingKeys.isNotEmpty) {
    runApp(_ConfigErrorApp(missingKeys: missingKeys));
    return;
  }

  // Manually initialize Firebase to resolve conflict with Google Maps
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: dotenv.env['FIREBASE_API_KEY']!,
      appId: dotenv.env['FIREBASE_APP_ID']!,
      messagingSenderId: dotenv.env['FIREBASE_MESSAGING_SENDER_ID']!,
      projectId: dotenv.env['FIREBASE_PROJECT_ID']!,
    ),
  );

  // Load environment variables (optional in dev)
  // Print the API key (first few chars only for security)
  final apiKey = dotenv.env['PLACES_API_KEY'] ?? 'not found';
  if (apiKey != 'not found') {
    final previewLength = apiKey.length > 4 ? 4 : apiKey.length;
    debugPrint('dotenv: .env loaded successfully. API key starts with: ${apiKey.substring(0, previewLength)}...');
  } else {
    debugPrint('dotenv: .env loaded but PLACES_API_KEY not found!');
  }

  // Initialize Supabase
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];

  if (supabaseUrl != null && supabaseAnonKey != null) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        localStorage: EmptyLocalStorage(),
      ),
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
  
    // Initialize service locator and router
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

      if (!isLoggedIn && state.matchedLocation != '/') {
        return '/';
      }

      if (isLoggedIn && state.matchedLocation == '/') {
        return '/home';
      }

      return null;
    },
  );

  final serviceLocator = ServiceLocator();
  await serviceLocator.initialize(router);
  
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
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => serviceLocator.notificationProvider,
        ),
      ],
            child: LoriApp(router: router),
    ),
  );
}

const _requiredEnvKeys = [
  'SUPABASE_URL',
  'SUPABASE_ANON_KEY',
  'FIREBASE_API_KEY',
  'FIREBASE_APP_ID',
  'FIREBASE_MESSAGING_SENDER_ID',
  'FIREBASE_PROJECT_ID',
];

/// Shown instead of the app when required values in `.env` are missing.
class _ConfigErrorApp extends StatelessWidget {
  const _ConfigErrorApp({required this.missingKeys});

  final List<String> missingKeys;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lori is not configured yet',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Fill in these values in the .env file at the project root '
                  '(copy .env.example if you have not), then rebuild the app:',
                ),
                const SizedBox(height: 12),
                for (final key in missingKeys)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('• $key',
                        style: const TextStyle(fontFamily: 'monospace')),
                  ),
                const SizedBox(height: 16),
                const Text('See README.md → Getting started.'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
