import 'package:flutter/material.dart';

class ReportDetailsScreen extends StatelessWidget {
  final String reportId;

  const ReportDetailsScreen({super.key, required this.reportId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Details'),
      ),
      body: Center(
        child: Text('Details for report: $reportId'),
      ),
    );
  }
}
