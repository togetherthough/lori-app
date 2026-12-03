import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/domain/repositories/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseReportRepository implements ReportRepository {
  // Get the Supabase client on-demand to prevent crashes on startup if
  // Supabase has not been initialized yet.
  SupabaseClient get _supabase => Supabase.instance.client;

  SupabaseReportRepository();

  @override
  Future<Report> submitReport(Report report) async {
    // The `toJson` method in the Report model is almost perfect,
    // but our table uses 'additional_details' (snake_case) instead of 'additionalDetails'.
    // We'll create a new map to ensure the keys match the database columns.
    // Build a mutable copy of the report JSON so we can tweak it for the database schema.
    final reportData = Map<String, dynamic>.from(report.toJson());

    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User is not authenticated.');
    }
    reportData['user_id'] = currentUser.id;

    // ---------------------------------------------------------------------
    // Hot-fix: The `location` key in `Report.toJson()` contains the address
    // as plain text (e.g. "Via Roma 1, Rome, Italy"). However, the
    // `location` column in the `reports` table is a PostGIS geometry, so
    // sending a free-form address string causes a Postgres "invalid geometry"
    // error.  We therefore rename the key to `address` (TEXT) if present and
    // remove the original `location` entry before inserting.
    // ---------------------------------------------------------------------
    // Remove plain-text location to avoid inserting invalid geometry/text column mismatch.
    reportData.remove('location');

    debugPrint('[SupabaseReportRepository] Attempting to insert report...');
    debugPrint('[SupabaseReportRepository] Data: ${jsonEncode(reportData)}');

    try {
      await _supabase.from('reports').insert(reportData);

      // After successfully inserting the report, invoke the Edge Function to send notifications.
      // This is wrapped in its own try-catch so that a notification failure doesn't block the UI.
      try {
        final response = await _supabase.functions.invoke(
          'send-notification-from-app',
          body: {'report': reportData},
        );
        if (response.status != 200) {
          debugPrint('[SupabaseReportRepository] ERROR: Failed to invoke notification function. Status: ${response.status}, Body: ${response.data}');
        } else {
          debugPrint('[SupabaseReportRepository] Successfully invoked notification function.');
        }
      } catch (e, stackTrace) {
        // Log the error but don't rethrow, as the primary goal (saving the report) was successful.
        debugPrint('[SupabaseReportRepository] ERROR: Exception when invoking notification function: ${e.toString()}');
        debugPrint(stackTrace.toString());
      }
      debugPrint('[SupabaseReportRepository] Insert successful!');

      // The report was successfully submitted. We can return the original report object
      // as confirmation. In a more complex scenario, you might want to fetch the
      // data back from the server to ensure it was stored correctly.
      return report;
    } catch (e, stackTrace) {
      debugPrint('[SupabaseReportRepository] ERROR: Caught exception: ${e.toString()}');
      debugPrint(stackTrace.toString());
      rethrow;
    }
  }

  @override
  Future<bool> deleteReport(String id) {
    throw UnimplementedError('deleteReport has not been implemented yet.');
  }

  @override
  Future<List<Report>> getNearbyReports(double latitude, double longitude, double radiusInKm) {
    throw UnimplementedError('getNearbyReports has not been implemented yet.');
  }

  @override
  Future<Report?> getReportById(String id) {
    throw UnimplementedError('getReportById has not been implemented yet.');
  }

  @override
  Future<List<Report>> getUserReports() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User is not authenticated.');
    }

    debugPrint('[SupabaseReportRepository] Fetching reports for user ${currentUser.id}...');
    try {
      final response = await _supabase
          .from('reports')
          .select()
          .eq('user_id', currentUser.id);

      if (response.isEmpty) {
        debugPrint('[SupabaseReportRepository] No reports found for this user.');
        return [];
      }

      final reports = (response as List)
          .map((reportData) => Report.fromJson(reportData))
          .toList();

      debugPrint('[SupabaseReportRepository] Successfully fetched ${reports.length} reports.');
      return reports;
    } catch (e, stackTrace) {
      debugPrint('[SupabaseReportRepository] ERROR fetching user reports: ${e.toString()}');
      debugPrint(stackTrace.toString());
      rethrow;
    }
  }

  @override
  Future<List<Report>> getAllReports() async {
    debugPrint('[SupabaseReportRepository] Fetching all reports...');
    try {
      // public_reports omits the reporter's user_id and filing_location.
      final response = await _supabase.from('public_reports').select();

      if (response.isEmpty) {
        debugPrint('[SupabaseReportRepository] No reports found.');
        return [];
      }

      final reports = (response as List)
          .map((reportData) => Report.fromJson(reportData))
          .toList();

      debugPrint('[SupabaseReportRepository] Successfully fetched ${reports.length} reports.');
      return reports;
    } catch (e, stackTrace) {
      debugPrint('[SupabaseReportRepository] ERROR fetching reports: ${e.toString()}');
      debugPrint(stackTrace.toString());
      rethrow;
    }
  }

  @override
  Future<Report> updateReport(Report report) {
    throw UnimplementedError('updateReport has not been implemented yet.');
  }
}
