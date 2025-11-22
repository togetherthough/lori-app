import 'package:flutter/material.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/notification_provider.dart';
import 'package:lori/app/presentation/widgets/notification_item.dart';
import 'package:provider/provider.dart';

class UserNotificationsScreen extends StatelessWidget {
  const UserNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notificationProvider = Provider.of<NotificationProvider>(context);
    final notifications = notificationProvider.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Notifications'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      backgroundColor: AppColors.background,
      body: notifications.isEmpty
          ? const Center(
              child: Text(
                'No notifications available.',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return NotificationItem(
                  notification: notification,
                  onDelete: () => notificationProvider.deleteNotification(notification.id),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemCount: notifications.length,
            ),
    );
  }
}
