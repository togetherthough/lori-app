import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:lori/app/presentation/routes/app_router.dart';
import 'package:lori/app/presentation/widgets/settings_item.dart';
import 'package:lori/app/presentation/widgets/previous_report_item.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final reportProvider = Provider.of<ReportProvider>(context, listen: false);
      final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);

      // Load user reports and settings
      await Future.wait([
        reportProvider.loadUserReports(),
        settingsProvider.loadSettings(),
      ]);
    } catch (e) {
      // Handle error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleSignOut(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.signOut();
    
    if (mounted) {
      Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
    }
  }
  
  void _toggleNotifications(SettingsProvider settingsProvider) async {
    await settingsProvider.toggleNotifications();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            settingsProvider.notificationsEnabled 
                ? 'Notifications enabled' 
                : 'Notifications disabled'
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
  
  void _toggleLocationSharing(SettingsProvider settingsProvider) async {
    await settingsProvider.toggleLocationSharing();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            settingsProvider.locationSharingEnabled 
                ? 'Location sharing enabled' 
                : 'Location sharing disabled'
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final reportProvider = Provider.of<ReportProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.mainText,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _handleSignOut(context),
            tooltip: 'Sign out',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Profile section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.buttonBackground,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person,
                              color: AppColors.mainText,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Jane Doe',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.mainText,
                              ),
                            ),
                            const Text(
                              'jane.doe@example.com',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // ID Verification section
                  Container(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          color: AppColors.secondaryText,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'ID Verification',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Verified',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(color: AppColors.divider),

                  // Previous Reports section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Previous Reports',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // List of previous reports
                        const PreviousReportItem(
                          title: 'Suspicious Activity',
                          location: 'Elm Street Park',
                          date: '2023-10-25 14:30',
                          status: 'Resolved',
                          statusColor: AppColors.green,
                          icon: Icons.warning_amber_rounded,
                        ),
                        const SizedBox(height: 12),
                        
                        const PreviousReportItem(
                          title: 'Car Accident',
                          location: 'Main Street',
                          date: '2023-10-20 09:15',
                          status: 'Resolved',
                          statusColor: AppColors.green,
                          icon: Icons.car_crash_outlined,
                        ),
                      ],
                    ),
                  ),
                  
                  const Divider(color: AppColors.divider),
                  
                  // Notification Settings section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Notification Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Notification settings
                        Row(
                          children: [
                            const Icon(
                              Icons.notifications_outlined,
                              color: AppColors.secondaryText,
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Push Notifications',
                                    style: TextStyle(
                                      color: AppColors.mainText,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Receive alerts and updates',
                                    style: TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: settingsProvider.notificationsEnabled,
                              onChanged: (value) => _toggleNotifications(settingsProvider),
                              activeColor: AppColors.green,
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: AppColors.secondaryText,
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Location Sharing',
                                    style: TextStyle(
                                      color: AppColors.mainText,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Share your location with trusted contacts',
                                    style: TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: settingsProvider.locationSharingEnabled,
                              onChanged: (value) => _toggleLocationSharing(settingsProvider),
                              activeColor: AppColors.green,
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        _buildNotificationSetting(
                          icon: Icons.security,
                          title: 'Security Updates',
                          subtitle: 'Receive important security announcements',
                          isEnabled: true,
                        ),
                      ],
                    ),
                  ),

                  const Divider(color: AppColors.divider),

                  // Account Settings section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Account Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Settings items
                        const SettingsItem(
                          icon: Icons.person_outline,
                          title: 'Profile Information',
                          subtitle: 'Manage your personal details',
                        ),
                        const Divider(color: AppColors.divider),
                        
                        const SettingsItem(
                          icon: Icons.lock_outline,
                          title: 'Change Password',
                          subtitle: 'Update your account password',
                        ),
                        const Divider(color: AppColors.divider),
                        
                        const SettingsItem(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy Settings',
                          subtitle: 'Control your data and sharing preferences',
                        ),
                        const Divider(color: AppColors.divider),
                        
                        const SettingsItem(
                          icon: Icons.settings,
                          title: 'App Preferences',
                          subtitle: 'Customize app behavior and notifications',
                        ),
                      ],
                    ),
                  ),

                  const Divider(color: AppColors.divider),

                  // Account Actions section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Account Actions',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Pause account
                        const SettingsItem(
                          icon: Icons.pause_circle_outline,
                          title: 'Pause Account',
                          subtitle: 'Temporarily disable your account',
                          iconColor: AppColors.secondaryText,
                        ),
                        const Divider(color: AppColors.divider),
                        
                        // Delete account
                        const SettingsItem(
                          icon: Icons.delete_outline,
                          title: 'Delete Account',
                          subtitle: 'Permanently delete your account and data',
                          iconColor: AppColors.emergency,
                          textColor: AppColors.emergency,
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildNotificationSetting({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isEnabled,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: AppColors.secondaryText,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.mainText,
                  fontSize: 16,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: isEnabled,
          onChanged: (value) {},
          activeColor: AppColors.green,
        ),
      ],
    );
  }
}
