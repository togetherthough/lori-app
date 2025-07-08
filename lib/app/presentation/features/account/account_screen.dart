import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:lori/app/presentation/features/auth/auth_gate.dart';
import 'package:lori/app/presentation/widgets/settings_item.dart';
import 'package:lori/app/presentation/widgets/previous_report_item.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:intl/intl.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserData();
    });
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
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const AuthGate()),
        (route) => false,
      );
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

  String _formatEnumName(String enumName) {
    if (enumName.isEmpty) return '';
    return enumName[0].toUpperCase() + enumName.substring(1);
  }

  Color _getStatusColor(ReportStatus status) {
    switch (status) {
      case ReportStatus.resolved:
        return AppColors.green;
      case ReportStatus.inProgress:
        return Colors.orange;
      case ReportStatus.pending:
        return AppColors.secondaryText;
    }
  }

  IconData _getReportIcon(ReportType type) {
    switch (type) {
      case ReportType.emergency:
        return Icons.local_hospital;
      case ReportType.suspicious:
        return Icons.warning_amber_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final reportProvider = Provider.of<ReportProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    
    final user = authProvider.user;
    final userName = user?.name ?? 'Guest User';
    final userEmail = user?.email ?? '';
    final profileImageUrl = user?.profileImageUrl;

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
                            color: AppColors.secondaryText.withOpacity(0.2),
                            image: profileImageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(profileImageUrl),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: profileImageUrl == null
                              ? Center(
                                  child: Text(
                                    userName.isNotEmpty ? userName.substring(0, 1).toUpperCase() : 'G',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.mainText,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.mainText,
                              ),
                            ),
                            Text(
                              userEmail,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const Divider(color: AppColors.divider),

                  // Previous Reports section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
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
                        reportProvider.userReports.isEmpty
                            ? const Text('No reports submitted yet.')
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: reportProvider.userReports.length,
                                itemBuilder: (context, index) {
                                  final report = reportProvider.userReports[index];
                                  return PreviousReportItem(
                                    title: _formatEnumName(report.type.name),
                                    location: report.location,
                                    date: DateFormat('yyyy-MM-dd HH:mm').format(report.timestamp.toLocal()),
                                    status: _formatEnumName(report.status.name),
                                    statusColor: _getStatusColor(report.status),
                                    icon: _getReportIcon(report.type),
                                  );
                                },
                              ),
                      ],
                    ),
                  ),

                  const Divider(color: AppColors.divider),

                  // Settings section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Notifications toggle
                        SettingsItem(
                          icon: Icons.notifications_outlined,
                          title: 'Push Notifications',
                          subtitle: 'Receive updates and alerts',
                          trailing: Switch(
                            value: settingsProvider.notificationsEnabled,
                            onChanged: (_) => _toggleNotifications(settingsProvider),
                            activeColor: AppColors.green,
                          ),
                        ),
                        
                        const SizedBox(height: 16),

                        // Location sharing toggle
                        SettingsItem(
                          icon: Icons.location_on_outlined,
                          title: 'Location Sharing',
                          subtitle: 'Allow access to your location for better features',
                          trailing: Switch(
                            value: settingsProvider.locationSharingEnabled,
                            onChanged: (_) => _toggleLocationSharing(settingsProvider),
                            activeColor: AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(color: AppColors.divider),

                  // More Options section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'More Options',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        SettingsItem(
                          icon: Icons.person_outline,
                          title: 'Profile Information',
                          subtitle: 'Manage your personal details',
                          onTap: () { /* TODO: Navigate to Profile Info Screen */ },
                        ),
                        Divider(color: AppColors.divider),
                        
                        SettingsItem(
                          icon: Icons.lock_outline,
                          title: 'Change Password',
                          subtitle: 'Update your account password',
                          onTap: () { /* TODO: Navigate to Change Password Screen */ },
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
                        
                        // Delete account
                        SettingsItem(
                          icon: Icons.delete_outline,
                          title: 'Delete Account',
                          subtitle: 'Permanently delete your account and data',
                          iconColor: AppColors.emergency,
                          textColor: AppColors.emergency,
                          onTap: () { /* TODO: Show confirmation dialog */ },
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

}
