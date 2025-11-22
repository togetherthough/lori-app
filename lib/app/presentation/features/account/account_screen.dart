import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/features/account/add_favourite_place_screen.dart';
import 'package:lori/app/presentation/features/account/user_notifications_screen.dart';
import 'package:lori/app/presentation/features/account/user_reports_screen.dart';
import 'package:lori/app/presentation/features/auth/auth_gate.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/providers/settings_provider.dart';
import 'package:lori/app/presentation/widgets/favourite_place_item.dart';
import 'package:lori/app/presentation/widgets/previous_report_item.dart';
import 'package:lori/app/presentation/providers/notification_provider.dart';
import 'package:lori/app/presentation/widgets/notification_item.dart';
import 'package:lori/app/presentation/widgets/settings_item.dart';
import 'package:provider/provider.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  static const double _reportCardApproxHeight = 96.0;
  static const double _reportListMaxHeight = 280.0;
  static const double _notificationCardApproxHeight = 120.0;
  static const double _notificationListMaxHeight = 300.0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserData();
    });
  }

  double _reportListHeight(int itemCount) {
    if (itemCount <= 0) return _reportCardApproxHeight;
    final estimated = itemCount * _reportCardApproxHeight;
    return estimated.clamp(_reportCardApproxHeight, _reportListMaxHeight);
  }

  bool _shouldShowReportScrollbar(int itemCount) {
    if (itemCount <= 0) return false;
    return itemCount * _reportCardApproxHeight > _reportListMaxHeight;
  }

  double _notificationListHeight(int itemCount) {
    if (itemCount <= 0) return _notificationCardApproxHeight;
    final estimated = itemCount * _notificationCardApproxHeight;
    return estimated.clamp(_notificationCardApproxHeight, _notificationListMaxHeight);
  }

  bool _shouldShowNotificationScrollbar(int itemCount) {
    if (itemCount <= 0) return false;
    return itemCount * _notificationCardApproxHeight > _notificationListMaxHeight;
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final reportProvider = Provider.of<ReportProvider>(context, listen: false);
      final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
      final favouritePlaceProvider = Provider.of<FavouritePlaceProvider>(context, listen: false);
      final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
      await Future.wait([
        reportProvider.loadUserReports(),
        settingsProvider.loadSettings(),
        favouritePlaceProvider.loadFavouritePlaces(),
        notificationProvider.loadNotifications(),
      ]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
          content: Text(settingsProvider.notificationsEnabled ? 'Notifications enabled' : 'Notifications disabled'),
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
          content: Text(settingsProvider.locationSharingEnabled ? 'Location sharing enabled' : 'Location sharing disabled'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatEnumName(String enumName) {
    if (enumName.isEmpty) return '';
    return enumName.split('.').last.replaceAll('_', ' ').split(' ').map((l) => l[0].toUpperCase() + l.substring(1)).join(' ');
  }

  Color _getStatusColor(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return Colors.blue;
      case ReportStatus.in_progress:
        return Colors.orange;
      case ReportStatus.resolved:
        return Colors.green;
      case ReportStatus.rejected:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getReportIcon(ReportType type) {
    switch (type) {
      case ReportType.pothole:
        return Icons.healing;
      case ReportType.street_light_outage:
        return Icons.lightbulb_outline;
      case ReportType.broken_pavement:
        return Icons.construction;
      case ReportType.road_safety_hazard:
        return Icons.warning_amber_outlined;
      default:
        return Icons.report_problem_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final reportProvider = Provider.of<ReportProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final favouritePlaceProvider = Provider.of<FavouritePlaceProvider>(context);
    final user = authProvider.user;
    final userReports = reportProvider.userReports;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _handleSignOut(context),
          ),
        ],
      ),
      backgroundColor: AppColors.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                // User Profile section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            user?.email?.isNotEmpty == true ? user!.email![0].toUpperCase() : 'U',
                            style: const TextStyle(color: Colors.white, fontSize: 24),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome!',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              user?.email ?? 'user@example.com',
                              style: const TextStyle(
                                color: AppColors.mainText,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: Divider(color: AppColors.divider)),

                // Settings section
                SliverToBoxAdapter(
                  child: Padding(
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
                        SettingsItem(
                          icon: Icons.notifications_none,
                          title: 'Enable Notifications',
                          subtitle: settingsProvider.notificationsEnabled ? 'Enabled' : 'Disabled',
                          trailing: Switch(
                            value: settingsProvider.notificationsEnabled,
                            onChanged: (_) => _toggleNotifications(settingsProvider),
                            activeColor: AppColors.primary,
                          ),
                        ),
                        const Divider(color: AppColors.divider),
                        SettingsItem(
                          icon: Icons.location_on_outlined,
                          title: 'Location Sharing',
                          subtitle: settingsProvider.locationSharingEnabled ? 'Enabled' : 'Disabled',
                          trailing: Switch(
                            value: settingsProvider.locationSharingEnabled,
                            onChanged: (_) => _toggleLocationSharing(settingsProvider),
                            activeColor: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: Divider(color: AppColors.divider)),

                // Notifications Section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Notifications',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        Consumer<NotificationProvider>(
                          builder: (context, provider, child) {
                            if (provider.notifications.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return TextButton(
                              onPressed: () {
                                provider.clearNotifications();
                              },
                              child: const Text('Clear All'),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                Consumer<NotificationProvider>(
                  builder: (context, notificationProvider, child) {
                    if (notificationProvider.isLoading) {
                      return const SliverToBoxAdapter(
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (notificationProvider.notifications.isEmpty) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
                          child: Center(
                            child: Text(
                              'No notifications in the last 24 hours.',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 16),
                            ),
                          ),
                        ),
                      );
                    }

                    final notifications = notificationProvider.notifications;

                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          children: [
                            SizedBox(
                              height: _notificationListHeight(notifications.length),
                              child: Scrollbar(
                                thumbVisibility: _shouldShowNotificationScrollbar(notifications.length),
                                child: ListView.separated(
                                  primary: false,
                                  padding: EdgeInsets.zero,
                                  physics: const ClampingScrollPhysics(),
                                  itemBuilder: (context, index) {
                                    final notification = notifications[index];
                                    return NotificationItem(
                                      notification: notification,
                                      onDelete: () {
                                        notificationProvider.deleteNotification(notification.id);
                                      },
                                    );
                                  },
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemCount: notifications.length,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0, bottom: 16.0),
                              child: TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => const UserNotificationsScreen(),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'View all notifications',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SliverToBoxAdapter(child: Divider(color: AppColors.divider)),

                // Previous Reports section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Text(
                      'Previous Reports',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.mainText,
                      ),
                    ),
                  ),
                ),
                if (userReports.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(
                        child: Text(
                          'You have not submitted any reports yet.',
                          style: TextStyle(color: AppColors.secondaryText),
                        ),
                      ),
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: SizedBox(
                        height: _reportListHeight(userReports.length),
                        child: Scrollbar(
                          thumbVisibility: _shouldShowReportScrollbar(userReports.length),
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            physics: const ClampingScrollPhysics(),
                            itemBuilder: (context, index) {
                              final report = userReports[index];
                              return PreviousReportItem(
                                icon: _getReportIcon(report.type),
                                title: _formatEnumName(report.type.toString()),
                                location: report.location,
                                status: _formatEnumName(report.status.toString()),
                                statusColor: _getStatusColor(report.status),
                                date: DateFormat.yMMMd().format(report.timestamp),
                              );
                            },
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemCount: userReports.length,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 16.0),
                      child: Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => const UserReportsScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'View all reports',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                const SliverToBoxAdapter(child: Divider(color: AppColors.divider)),

                // Favourite Places section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Favourite Places',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.mainText,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, color: AppColors.primary),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (context) => const AddFavouritePlaceScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                favouritePlaceProvider.favouritePlaces.isEmpty
                    ? const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(
                            child: Text(
                              'You have not added any favourite places yet.',
                              style: TextStyle(color: AppColors.secondaryText),
                            ),
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.all(16.0),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final place = favouritePlaceProvider.favouritePlaces[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: FavouritePlaceItem(
                                  place: place,
                                  onDelete: () {
                                    favouritePlaceProvider.deleteFavouritePlace(place.id);
                                  },
                                ),
                              );
                            },
                            childCount: favouritePlaceProvider.favouritePlaces.length,
                          ),
                        ),
                      ),

                const SliverToBoxAdapter(child: Divider(color: AppColors.divider)),

                // More Options section
                SliverToBoxAdapter(
                  child: Padding(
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
                          onTap: () { /* TODO: Implement navigation */ },
                        ),
                        const Divider(color: AppColors.divider),
                        SettingsItem(
                          icon: Icons.lock_outline,
                          title: 'Change Password',
                          subtitle: 'Update your account password',
                          onTap: () { /* TODO: Implement navigation */ },
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: Divider(color: AppColors.divider)),

                // Account Actions section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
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
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
    );
  }
}
