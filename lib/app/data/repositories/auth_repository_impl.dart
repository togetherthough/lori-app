import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:lori/app/domain/models/user.dart';
import 'package:lori/app/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final supabase.SupabaseClient _supabaseClient;

  AuthRepositoryImpl({supabase.SupabaseClient? supabaseClient})
      : _supabaseClient = supabaseClient ?? supabase.Supabase.instance.client;

  @override
  Stream<User?> get authStateChanges {
    return _supabaseClient.auth.onAuthStateChange.map((authState) {
      final supabaseUser = authState.session?.user;
      if (supabaseUser == null) {
        return null;
      }
      return User(
        id: supabaseUser.id,
        email: supabaseUser.email ?? '',
        name: supabaseUser.userMetadata?['full_name'] ?? '',
        isVerified: supabaseUser.emailConfirmedAt != null,
        monitoredAreas: [],
        notificationSettings: {},
      );
    });
  }

  @override
  Future<User?> createUserWithEmailAndPassword(String email, String password) async {
    try {
      final response = await _supabaseClient.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: kIsWeb ? null : 'com.togetherthough.lori://auth-callback',
      );
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        return null;
      }
      return User(
        id: supabaseUser.id,
        email: supabaseUser.email ?? '',
        name: supabaseUser.userMetadata?['full_name'] ?? '',
        isVerified: supabaseUser.emailConfirmedAt != null,
        monitoredAreas: [],
        notificationSettings: {},
      );
    } catch (e) {
      print(e);
      return null;
    }
  }

  @override
  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    try {
      final response = await _supabaseClient.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        return null;
      }
      return User(
        id: supabaseUser.id,
        email: supabaseUser.email ?? '',
        name: supabaseUser.userMetadata?['full_name'] ?? '',
        isVerified: supabaseUser.emailConfirmedAt != null,
        monitoredAreas: [],
        notificationSettings: {},
      );
    } catch (e) {
      print(e);
      return null;
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _supabaseClient.auth.signInWithOAuth(
        supabase.OAuthProvider.google,
        redirectTo: 'com.togetherthough.lori://auth-callback',
      );
    } catch (e) {
      print(e);
    }
  }

  @override
  Future<void> signOut() async {
    await _supabaseClient.auth.signOut();
  }

  @override
  User? getCurrentUser() {
    final supabaseUser = _supabaseClient.auth.currentUser;
    if (supabaseUser == null) {
      return null;
    }
    return User(
      id: supabaseUser.id,
      email: supabaseUser.email ?? '',
      name: supabaseUser.userMetadata?['full_name'] ?? '',
      isVerified: supabaseUser.emailConfirmedAt != null,
      monitoredAreas: [],
      notificationSettings: {},
    );
  }

  @override
  Future<void> updateFcmToken(String token) async {
    final user = getCurrentUser();
    if (user != null) {
      try {
        await _supabaseClient
            .from('profiles')
            .update({'fcm_token': token})
            .eq('id', user.id);
      } catch (e) {
        print('Error updating FCM token: $e');
      }
    }
  }
}
