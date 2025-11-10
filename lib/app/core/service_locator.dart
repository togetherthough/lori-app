import 'package:flutter/material.dart';
import 'package:lori/app/data/repositories/auth_repository_impl.dart';
import 'package:lori/app/data/repositories/supabase_report_repository.dart';
import 'package:lori/app/domain/repositories/auth_repository.dart';
import 'package:lori/app/data/services/api_service.dart';
import 'package:lori/app/data/services/api_service_impl.dart';
import 'package:lori/app/data/services/local_storage_service.dart';
import 'package:lori/app/data/services/local_storage_service_impl.dart';
import 'package:lori/app/domain/repositories/report_repository.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/data/repositories/favourite_place_repository.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
import 'package:lori/app/presentation/providers/notification_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:lori/app/services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service locator for dependency injection
class ServiceLocator {
  // Singleton instance
  static final ServiceLocator _instance = ServiceLocator._internal();
  
  factory ServiceLocator() => _instance;
  
  ServiceLocator._internal();
  
  // Services
  late ApiService _apiService;
  late LocalStorageService _localStorageService;
  
  // Repositories
  late ReportRepository _reportRepository;
  late AuthRepository _authRepository;
  late FavouritePlaceRepository _favouritePlaceRepository;
  
  // Providers
  late AuthProvider _authProvider;
  late ReportProvider _reportProvider;
  late SettingsProvider _settingsProvider;
  late LocationProvider _locationProvider;
  late FavouritePlaceProvider _favouritePlaceProvider;
  late NotificationProvider _notificationProvider;
  late NotificationService _notificationService;
  
  /// Initialize all dependencies
    Future<void> initialize(GoRouter router) async {
    // Validate Supabase initialization
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null && client.auth.currentUser == null) {
        debugPrint('[ServiceLocator] Supabase client initialized successfully');
      }
    } catch (e) {
      debugPrint('[ServiceLocator] ERROR: Supabase is not initialized! Make sure SUPABASE_URL and SUPABASE_ANON_KEY are set in .env');
      throw Exception('Supabase initialization failed. Please check your .env configuration.');
    }
    
    // Initialize services
    _localStorageService = LocalStorageServiceImpl();
    _apiService = ApiServiceImpl();
    
    // Initialize repositories
    _reportRepository = SupabaseReportRepository();
    _authRepository = AuthRepositoryImpl();
    _favouritePlaceRepository = FavouritePlaceRepository();
    
    // Initialize providers
    _authProvider = AuthProvider(_authRepository);
    _reportProvider = ReportProvider(_reportRepository);
    _settingsProvider = SettingsProvider(_apiService, _localStorageService);
    _locationProvider = LocationProvider();
    _favouritePlaceProvider = FavouritePlaceProvider(_favouritePlaceRepository);
    _notificationProvider = NotificationProvider(_localStorageService);
    _notificationService = NotificationService(router);
    await _notificationService.initialize();
    
    // Initialize provider states
    await _settingsProvider.initialize();
  }
  
  // Service getters
  ApiService get apiService => _apiService;
  LocalStorageService get localStorageService => _localStorageService;
  
  // Repository getters
  ReportRepository get reportRepository => _reportRepository;
  AuthRepository get authRepository => _authRepository;
  FavouritePlaceRepository get favouritePlaceRepository => _favouritePlaceRepository;
  
  // Provider getters
  AuthProvider get authProvider => _authProvider;
  ReportProvider get reportProvider => _reportProvider;
  SettingsProvider get settingsProvider => _settingsProvider;
  LocationProvider get locationProvider => _locationProvider;
    FavouritePlaceProvider get favouritePlaceProvider => _favouritePlaceProvider;
  NotificationService get notificationService => _notificationService;
  NotificationProvider get notificationProvider => _notificationProvider;
}
