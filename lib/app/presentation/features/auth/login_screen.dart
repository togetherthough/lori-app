import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/routes/app_router.dart';
import 'package:lori/app/presentation/widgets/custom_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.buttonBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Icon(
                    Icons.shield_outlined,
                    color: AppColors.mainText,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 48),
              
              // Google Sign In Button
              authProvider.isLoading
              ? const CircularProgressIndicator(color: AppColors.primary)
              : Column(
                  children: [
                    CustomButton(
                      text: 'Sign in with Google',
                      icon: Icons.g_mobiledata,
                      onPressed: _handleGoogleSignIn,
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      text: 'Sign in with Facebook',
                      icon: Icons.facebook,
                      onPressed: _handleFacebookSignIn,
                    ),
                  ],
                ),
              const SizedBox(height: 24),
              
              // Sign Up and Guest Links
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Don't have an account?",
                        style: TextStyle(
                          color: AppColors.secondaryText,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // TODO: Implement sign up flow
                        },
                        child: const Text(
                          'Sign up',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _handleAnonymousSignIn,
                    child: const Text(
                      'Continue as guest',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleGoogleSignIn() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.signInWithGoogle();
    
    if (success && mounted) {
      Navigator.pushReplacementNamed(context, AppRouter.homeRoute);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.error ?? 'Sign-in failed')),
      );
    }
  }

  void _handleFacebookSignIn() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.signInWithFacebook();
    
    if (success && mounted) {
      Navigator.pushReplacementNamed(context, AppRouter.homeRoute);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.error ?? 'Sign-in failed')),
      );
    }
  }
  
  void _handleAnonymousSignIn() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.signInAnonymously();
    
    if (success && mounted) {
      Navigator.pushReplacementNamed(context, AppRouter.homeRoute);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.error ?? 'Sign-in failed')),
      );
    }
  }
}
