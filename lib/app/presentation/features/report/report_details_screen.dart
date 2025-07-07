import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';

class ReportDetailsScreen extends StatelessWidget {
  final String reportId;

  const ReportDetailsScreen({super.key, required this.reportId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Details'),
      ),
      body: FutureBuilder<Report?>(
        future: Provider.of<ReportProvider>(context, listen: false).getReportById(reportId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Report not found.'));
          } else {
            final report = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                children: [
                  Text(report.description, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(report.description),
                  const SizedBox(height: 8),
                  Text('Location: (${report.incidentLatitude}, ${report.incidentLongitude})'),
                  const SizedBox(height: 8),
                  Text('Status: ${report.status.name}'),
                  const SizedBox(height: 8),
                  Text('Type: ${report.type.name}'),
                  const SizedBox(height: 8),
                  Text('Timestamp: ${report.timestamp}'),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
