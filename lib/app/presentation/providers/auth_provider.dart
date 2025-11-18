import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lori/app/core/service_locator.dart';
import 'package:lori/app/domain/models/user.dart';
import 'package:lori/app/domain/repositories/auth_repository.dart';

/// Provider for handling authentication state
class AuthProvider with ChangeNotifier {
  final AuthRepository _authRepository;

  User? _user;
  bool _isLoading = false;
  String? _error;
  late final StreamSubscription<User?> _authStateSubscription;

  AuthProvider(this._authRepository) {
    // Get current user synchronously on initialization
    _user = _authRepository.getCurrentUser();
    debugPrint('[AuthProvider] Initialized with user: ${_user?.email ?? "null"}');
    
    // Listen for auth state changes
    _authStateSubscription = _authRepository.authStateChanges.listen((user) async {
      debugPrint('[AuthProvider] Auth state changed: ${user?.email ?? "null"}');
      _user = user;
      
      // If user just logged in, refresh FCM token
      if (user != null) {
        debugPrint('[AuthProvider] User logged in, refreshing FCM token...');
        try {
          await ServiceLocator().notificationService.refreshToken();
        } catch (e) {
          debugPrint('[AuthProvider] Error refreshing FCM token: $e');
        }
      }
      
      notifyListeners();
    });
  }

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  String? get error => _error;

  Future<void> _handleAuth(Future<void> Function() authAction) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await authAction();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithEmailAndPassword(String email, String password) async {
    await _handleAuth(() => _authRepository.signInWithEmailAndPassword(email, password));
  }

  Future<void> createUserWithEmailAndPassword(String email, String password) async {
    await _handleAuth(() => _authRepository.createUserWithEmailAndPassword(email, password));
  }

  Future<void> signInWithGoogle() async {
    await _handleAuth(() => _authRepository.signInWithGoogle());
  }

  Future<void> signOut() async {
    await _handleAuth(() => _authRepository.signOut());
  }

  @override
  void dispose() {
    _authStateSubscription.cancel();
    super.dispose();
  }
}
