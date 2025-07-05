import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:lori/app/domain/models/suspicious_activity_report.dart';

class ReportService {
  static const _fileName = 'suspicious_activity_reports.json';

  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<File> get _localFile async {
    final path = await _localPath;
    return File('$path/$_fileName');
  }

  Future<List<SuspiciousActivityReport>> loadReports() async {
    try {
      final file = await _localFile;
      if (!await file.exists()) {
        return [];
      }
      final contents = await file.readAsString();
      final List<dynamic> json = jsonDecode(contents);
      return json.map((e) => SuspiciousActivityReport.fromJson(e)).toList();
    } catch (e) {
      print('Error loading reports: $e');
      return [];
    }
  }

  Future<void> saveReport(SuspiciousActivityReport report) async {
    try {
      final file = await _localFile;
      final reports = await loadReports();
      reports.add(report);
      final json = reports.map((e) => e.toJson()).toList();
      await file.writeAsString(jsonEncode(json));
    } catch (e) {
      print('Error saving report: $e');
    }
  }
}
