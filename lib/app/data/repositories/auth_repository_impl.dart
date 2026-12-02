import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:lori/app/domain/models/user.dart';
import 'package:lori/app/domain/repositories/auth_repository.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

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
      debugPrint('[AuthRepositoryImpl] Error creating user: $e');
      rethrow;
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
      debugPrint('[AuthRepositoryImpl] Error signing in: $e');
      rethrow;
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      // Initialize Google Sign In with Web Client ID for ID token
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: dotenv.env['GOOGLE_WEB_CLIENT_ID'],
        scopes: ['email', 'profile'],
      );

      // Sign out first to force account selection
      await googleSignIn.signOut();

      // Trigger the native Google Sign-In flow
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        // User cancelled the sign-in
        debugPrint('[AuthRepositoryImpl] Google Sign-In cancelled by user');
        return;
      }

      // Get the Google authentication tokens
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw Exception('Failed to get ID token from Google Sign-In');
      }

      // Sign in to Supabase using the Google ID token
      await _supabaseClient.auth.signInWithIdToken(
        provider: supabase.OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      debugPrint('[AuthRepositoryImpl] Successfully signed in with Google');
    } catch (e) {
      debugPrint('[AuthRepositoryImpl] Error signing in with Google: $e');
      rethrow;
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
        debugPrint('[AuthRepositoryImpl] Saving FCM token for user ${user.id}');
        await _supabaseClient
            .from('profiles')
            .upsert({
              'id': user.id,
              'fcm_token': token,
            });
        debugPrint('[AuthRepositoryImpl] FCM token saved successfully');
      } catch (e) {
        debugPrint('[AuthRepositoryImpl] Error updating FCM token: $e');
        rethrow; // Don't silently fail - let the error bubble up
      }
    } else {
      debugPrint('[AuthRepositoryImpl] Cannot save FCM token - no user logged in');
    }
  }
}
