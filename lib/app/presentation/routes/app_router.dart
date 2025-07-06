import 'package:flutter/material.dart';
import 'package:lori/app/presentation/features/account/account_screen.dart';
import 'package:lori/app/presentation/features/auth/login_screen.dart';
import 'package:lori/app/presentation/features/home/home_screen.dart';
import 'package:lori/app/presentation/features/report/emergency_report_screen.dart';
import 'package:lori/app/presentation/features/report/suspicious_report_screen.dart';
import 'package:lori/app/presentation/features/report/report_details_screen.dart';

class AppRouter {
  // Route names
  static const String loginRoute = '/login';
  static const String homeRoute = '/home';
  static const String suspiciousReportRoute = '/report/suspicious';
  static const String emergencyReportRoute = '/report/emergency';
  static const String accountRoute = '/account';
  static const String reportDetailsRoute = '/report/details';

  // Route generator
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case loginRoute:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case homeRoute:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case suspiciousReportRoute:
        return MaterialPageRoute(builder: (_) => const SuspiciousReportScreen());
      case emergencyReportRoute:
        return MaterialPageRoute(builder: (_) => const EmergencyReportScreen());
      case accountRoute:
        return MaterialPageRoute(builder: (_) => const AccountScreen());
      case reportDetailsRoute:
        final reportId = settings.arguments as String;
        return MaterialPageRoute(builder: (_) => ReportDetailsScreen(reportId: reportId));
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
