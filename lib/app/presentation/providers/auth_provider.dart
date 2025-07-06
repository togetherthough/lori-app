import 'package:flutter/material.dart';
import 'package:lori/app/data/services/api_service.dart';
import 'package:lori/app/data/services/local_storage_service.dart';
import 'package:lori/app/domain/models/user.dart';

/// Provider for handling authentication state
class AuthProvider with ChangeNotifier {
  final ApiService _apiService;
  final LocalStorageService _localStorageService;
  
  User? _currentUser;
  bool _isLoading = false;
  String? _error;
  
  AuthProvider(this._apiService, this._localStorageService);
  
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  String? get error => _error;
  
  /// Initialize the auth state from local storage
  Future<void> initialize() async {
    debugPrint('AuthProvider: Initializing...');
    _isLoading = true;
    notifyListeners();

    try {
      // Try to get auth token from local storage
      debugPrint('AuthProvider: Getting auth token from local storage...');
      final token = await _localStorageService.getAuthToken();
      debugPrint('AuthProvider: Auth token is ${token == null ? "null" : "found"}.');

      if (token != null) {
        // If token exists, get current user
        debugPrint('AuthProvider: Getting current user from API...');
        final user = await _apiService.getCurrentUser();
        _currentUser = user;
        debugPrint('AuthProvider: Current user is ${user.id}.');
      }

      _error = null;
    } catch (e) {
      _error = 'Failed to initialize: ${e.toString()}';
      debugPrint('AuthProvider: Error during initialization: $_error');
    } finally {
      _isLoading = false;
      notifyListeners();
      debugPrint('AuthProvider: Initialization finished.');
    }
  }
  
  /// Sign in anonymously
  Future<bool> signInAnonymously() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final user = await _apiService.signInAnonymously();
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Anonymous sign-in failed: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Sign in with Google
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final user = await _apiService.signInWithGoogle();
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Google sign-in failed: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Sign in with Facebook
  Future<bool> signInWithFacebook() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final user = await _apiService.signInWithFacebook();
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Facebook sign-in failed: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Sign out
  Future<bool> signOut() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final success = await _apiService.signOut();
      if (success) {
        _currentUser = null;
        await _localStorageService.clearAuthToken();
        await _localStorageService.clearUserData();
      }
      notifyListeners();
      return success;
    } catch (e) {
      _error = 'Sign-out failed: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Update user profile
  Future<bool> updateUserProfile(User updatedUser) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final user = await _apiService.updateUserProfile(updatedUser);
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Profile update failed: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Verify user identity
  Future<bool> verifyIdentity(Map<String, dynamic> verificationData) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final success = await _apiService.verifyUserIdentity(verificationData);
      if (success && _currentUser != null) {
        _currentUser = _currentUser!.copyWith(isVerified: true);
      }
      notifyListeners();
      return success;
    } catch (e) {
      _error = 'Identity verification failed: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
