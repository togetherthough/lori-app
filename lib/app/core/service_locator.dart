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
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';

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
  
  // Providers
  late AuthProvider _authProvider;
  late ReportProvider _reportProvider;
  late SettingsProvider _settingsProvider;
  late LocationProvider _locationProvider;
  
  /// Initialize all dependencies
  Future<void> initialize() async {
    // Initialize services
    _localStorageService = LocalStorageServiceImpl();
    _apiService = ApiServiceImpl();
    
    // Initialize repositories
    _reportRepository = SupabaseReportRepository();
    _authRepository = AuthRepositoryImpl();
    
    // Initialize providers
    _authProvider = AuthProvider(_authRepository);
    _reportProvider = ReportProvider(_reportRepository);
    _settingsProvider = SettingsProvider(_apiService, _localStorageService);
    _locationProvider = LocationProvider();
    
    // Initialize provider states
    await _settingsProvider.initialize();
  }
  
  // Service getters
  ApiService get apiService => _apiService;
  LocalStorageService get localStorageService => _localStorageService;
  
  // Repository getters
  ReportRepository get reportRepository => _reportRepository;
  AuthRepository get authRepository => _authRepository;
  
  // Provider getters
  AuthProvider get authProvider => _authProvider;
  ReportProvider get reportProvider => _reportProvider;
  SettingsProvider get settingsProvider => _settingsProvider;
  LocationProvider get locationProvider => _locationProvider;
}
