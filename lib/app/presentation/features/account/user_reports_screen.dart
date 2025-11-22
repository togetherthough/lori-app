import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/widgets/previous_report_item.dart';
import 'package:provider/provider.dart';

class UserReportsScreen extends StatelessWidget {
  const UserReportsScreen({super.key});

  String _formatEnumName(String enumName) {
    if (enumName.isEmpty) return '';
    return enumName
        .split('.')
        .last
        .replaceAll('_', ' ')
        .split(' ')
        .map((part) => part.isEmpty ? part : part[0].toUpperCase() + part.substring(1))
        .join(' ');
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

  @override
  Widget build(BuildContext context) {
    final reportProvider = Provider.of<ReportProvider>(context);
    final reports = reportProvider.userReports;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All My Reports'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      backgroundColor: AppColors.background,
      body: reports.isEmpty
          ? const Center(
              child: Text(
                'You have not submitted any reports yet.',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemBuilder: (context, index) {
                final report = reports[index];
                return PreviousReportItem(
                  icon: _getReportIcon(report.type),
                  title: _formatEnumName(report.type.toString()),
                  location: report.location,
                  status: _formatEnumName(report.status.toString()),
                  statusColor: _getStatusColor(report.status),
                  date: DateFormat.yMMMd().format(report.timestamp),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemCount: reports.length,
            ),
    );
  }
}
