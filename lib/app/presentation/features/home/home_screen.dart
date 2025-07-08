import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lori/app/presentation/features/report/emergency_report_screen.dart';
import 'package:lori/app/presentation/features/report/report_details_screen.dart';
import 'package:lori/app/presentation/features/report/suspicious_report_screen.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/widgets/platform_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Completer<GoogleMapController> _mapController = Completer();

  // Timer for tracking emergency button press duration
  Timer? _emergencyPressTimer;
  bool _isEmergencyButtonPressed = false;

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  final String _emergencyPhoneNumber = "911"; // Default emergency number

  @override
  void initState() {
    super.initState();
    // Defer the initialization until after the first frame is built.
    // This ensures that the context is fully available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  Timer? _cameraMoveDebounce;

  void _onCameraMove(CameraPosition position) {
    if (_cameraMoveDebounce?.isActive ?? false) _cameraMoveDebounce!.cancel();
    _cameraMoveDebounce = Timer(const Duration(milliseconds: 500), () async {
      final GoogleMapController controller = await _mapController.future;
      final LatLngBounds visibleRegion = await controller.getVisibleRegion();
      if (mounted) {
        Provider.of<ReportProvider>(context, listen: false).updateVisibleReports(visibleRegion);
      }
    });
  }

  Future<void> _initialize() async {
    if (!mounted) return;

    debugPrint('[HomeScreen] Initializing...');
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);
    final reportProvider = Provider.of<ReportProvider>(context, listen: false);

    try {
      // Initialize location provider. It will fetch location in the background.
      locationProvider.init();

      // Load all reports.
      await reportProvider.loadAllReports();

      // After reports are loaded and the map is ready, update visible markers.
      final GoogleMapController controller = await _mapController.future;
      final LatLngBounds visibleRegion = await controller.getVisibleRegion();
      if (mounted) {
        reportProvider.updateVisibleReports(visibleRegion);
      }
    } catch (error) {
      debugPrint('[HomeScreen] Error during initialization: $error');
    }
  }

  // Handle search input changes with debounce
  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
      if (query.trim().isNotEmpty) {
        locationProvider.searchPlace(query);
      } else {
        locationProvider.clearSearch();
      }
    });
  }

  // Handle when a search result is selected
  void _onSearchResultSelected(dynamic prediction) {
    final provider = Provider.of<LocationProvider>(context, listen: false);

    if (prediction is Map<String, dynamic>) {
      provider.selectSearchResult2(prediction);
    } else {
      try {
        provider.selectSearchResult(prediction);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error accessing location details')),
          );
        }
      }
    }

    _searchController.clear();
    provider.clearSearch();
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _emergencyPressTimer?.cancel();
    _debounceTimer?.cancel();
    _cameraMoveDebounce?.cancel();
    super.dispose();
  }

  // Method to call emergency services
  Future<void> _callEmergencyServices() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: _emergencyPhoneNumber);
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Cannot Make Call'),
              content: const Text('Unable to access the phone dialer. Please manually dial your local emergency number.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      // Handle potential errors
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error making call: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final locationProvider = Provider.of<LocationProvider>(context);

    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Builder(builder: (context) {
              final user = Provider.of<AuthProvider>(context, listen: false).user;

              if (user == null) {
                // Guest user view
                return const UserAccountsDrawerHeader(
                  accountName: Text('Guest'),
                  accountEmail: Text(''),
                  currentAccountPicture: CircleAvatar(
                    backgroundColor: Colors.grey,
                    child: Icon(Icons.person, size: 40, color: Colors.white),
                  ),
                );
              }

              // Authenticated user view
              final String userName = user.name;
              final String? avatarUrl = user.profileImageUrl;
              final String email = user.email;

              return UserAccountsDrawerHeader(
                accountName: Text(userName),
                accountEmail: Text(email),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.grey,
                  backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty) ? NetworkImage(avatarUrl) : null,
                  child: (avatarUrl == null || avatarUrl.isEmpty)
                      ? Text(
                          (userName.isNotEmpty)
                              ? userName[0].toUpperCase()
                              : (email.isNotEmpty) ? email[0].toUpperCase() : 'A',
                          style: const TextStyle(fontSize: 40.0, color: Colors.white),
                        )
                      : null,
                ),
              );
            }),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Profile'),
              onTap: () { /* TODO: Implement Profile Screen Navigation */ },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () { /* TODO: Implement Settings Screen Navigation */ },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign Out'),
              onTap: () {
                authProvider.signOut();
                Navigator.of(context).pop(); // Close the drawer
              },
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // Map view
          Positioned.fill(
            child: Consumer2<LocationProvider, ReportProvider>(
              builder: (context, locationProvider, reportProvider, child) {
                // Convert reports to the format expected by PlatformMap
                final List<Map<String, dynamic>> reportMarkers =
                    reportProvider.visibleReports.map((report) {
                  return {
                    'id': report.id,
                    'title': report.description,
                    'latitude': report.incidentLatitude,
                    'longitude': report.incidentLongitude,
                    'snippet': 'Type: ${report.type.name}',
                    'type': report.type.name,
                  };
                }).toList();

                return GestureDetector(
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    final locationProvider = Provider.of<LocationProvider>(context, listen: false);
                    locationProvider.clearSearch();
                    _searchController.clear();
                  },
                  child: PlatformMap(
                    latitude: locationProvider.latitude,
                    longitude: locationProvider.longitude,
                    markers: reportMarkers,
                    onMapCreated: (controller) {
                      locationProvider.onMapCreated(controller);
                      if (!_mapController.isCompleted) {
                        _mapController.complete(controller);
                      }
                    },
                    onCameraMove: _onCameraMove,
                    onMapTap: (_) {
                      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
                      locationProvider.clearSearch();
                      _searchController.clear();
                      FocusScope.of(context).unfocus();
                    },
                    onMarkerTap: (marker) {
                      final reportId = marker.markerId.value;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ReportDetailsScreen(reportId: reportId),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),

          // Search bar and suggestions
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(builder: (context) {
                  return Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: AppColors.buttonBackground,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.menu, color: AppColors.secondaryText, size: 30),
                      onPressed: () {
                        Scaffold.of(context).openDrawer();
                      },
                    ),
                  );
                }),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.buttonBackground,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: _searchController,
                              decoration: const InputDecoration(
                                hintText: 'Search for places...',
                                prefixIcon: Icon(Icons.search, color: AppColors.secondaryText),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              ),
                              style: const TextStyle(color: AppColors.mainText),
                              onChanged: _onSearchChanged,
                              onSubmitted: (query) {
                                if (locationProvider.predictions.isNotEmpty) {
                                  _onSearchResultSelected(locationProvider.predictions.first);
                                }
                              },
                              textInputAction: TextInputAction.search,
                            ),
                            if (locationProvider.predictions.isNotEmpty)
                              const Divider(height: 1, color: AppColors.secondaryText),
                            if (locationProvider.predictions.isNotEmpty)
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 200),
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  itemCount: locationProvider.predictions.length > 3 ? 3 : locationProvider.predictions.length,
                                  itemBuilder: (context, index) {
                                    final prediction = locationProvider.predictions[index];
                                    return ListTile(
                                      title: Text(prediction.fullText, style: const TextStyle(color: AppColors.mainText)),
                                      onTap: () {
                                        _onSearchResultSelected(prediction);
                                      },
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    color: AppColors.buttonBackground,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.my_location, color: AppColors.secondaryText, size: 30),
                    onPressed: () {
                      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
                      locationProvider.centerOnCurrentLocation();
                    },
                  ),
                ),
              ],
            ),
          ),

          // Bottom control panel
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Button row - reports and emergency
                Row(
                  children: [
                    // Regular Report Button
                    Expanded(
                      child: Container(
                        height: 48,
                        margin: const EdgeInsets.only(right: 8),
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SuspiciousReportScreen())),
                          icon: const Icon(Icons.report_outlined, color: AppColors.mainText),
                          label: const Text('Report'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.buttonBackground,
                            foregroundColor: AppColors.mainText,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    ),
                    
                    // Emergency Report Button
                    Expanded(
                      child: Container(
                        height: 48,
                        margin: const EdgeInsets.only(left: 8),
                        child: GestureDetector(
                          onLongPressStart: (_) {
                            setState(() {
                              _isEmergencyButtonPressed = true;
                            });
                            _emergencyPressTimer = Timer(const Duration(seconds: 3), () {
                              _callEmergencyServices();
                            });
                          },
                          onLongPressEnd: (_) {
                            setState(() {
                              _isEmergencyButtonPressed = false;
                            });
                            _emergencyPressTimer?.cancel();
                          },
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const EmergencyReportScreen())),
                            icon: const Icon(Icons.warning_amber_rounded, color: Colors.white),
                            label: Text(_isEmergencyButtonPressed ? 'Hold for Emergency Call' : 'Emergency'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isEmergencyButtonPressed 
                                  ? AppColors.emergency.withOpacity(0.8)
                                  : AppColors.emergency,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
