import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/auth_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/routes/app_router.dart';
import 'package:lori/app/presentation/widgets/platform_map.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Timer for tracking emergency button press duration
  Timer? _emergencyPressTimer;
  bool _isEmergencyButtonPressed = false;
  bool _isAddingMarker = false;
  final String _emergencyPhoneNumber = "911"; // Default emergency number, can be changed based on location
  @override
  void initState() {
    super.initState();
    // Load nearby reports when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
      final reportProvider = Provider.of<ReportProvider>(context, listen: false);
      
      // Get current location
      locationProvider.getCurrentLocation().then((_) {
        // Load nearby reports based on current location
        reportProvider.loadNearbyReports(
          locationProvider.latitude,
          locationProvider.longitude,
        ).then((_) {
          // Update map markers based on reports
          locationProvider.updateMarkersFromReports(reportProvider.nearbyReports);
        });
      });
    });
  }
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _emergencyPressTimer?.cancel();
    super.dispose();
  }

  // Method to call emergency services
  Future<void> _callEmergencyServices() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: _emergencyPhoneNumber);
    
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        // Show error dialog if unable to launch phone app
        if (context.mounted) {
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
      // Handle any exceptions
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error making call: $e')),
        );
      }
    }
  }

  /// Handle map tap to add a marker
  void _handleMapTap(LatLng position, BuildContext context) {
    if (_isAddingMarker) {
      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
      
      // Generate a unique ID for the marker
      final String markerId = 'user_marker_${DateTime.now().millisecondsSinceEpoch}';
      
      // Add the marker with the current selected category
      locationProvider.addMarker(
        markerId,
        position.latitude,
        position.longitude,
        title: 'User Marker',
        type: locationProvider.selectedMarkerCategory,
      );
      
      // Turn off marker adding mode
      setState(() {
        _isAddingMarker = false;
      });
      
      // Show confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Marker added (${locationProvider.selectedMarkerCategory})')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final locationProvider = Provider.of<LocationProvider>(context);
    final reportProvider = Provider.of<ReportProvider>(context);
    
    return Scaffold(
      body: Stack(
        children: [
          // Platform-aware map with loading indicator (taking full screen now)
          locationProvider.isLoading || reportProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Positioned.fill(
                  child: PlatformMap(
                    latitude: locationProvider.latitude,
                    longitude: locationProvider.longitude,
                    markers: locationProvider.markers,
                    onMapTap: (LatLng position) => _handleMapTap(position, context),
                  ),
                ),
          
          // Search bar at the top
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.buttonBackground,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Search for places...',
                        prefixIcon: Icon(Icons.search, color: AppColors.secondaryText),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      style: const TextStyle(color: AppColors.mainText),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Profile button - no longer a Positioned inside Row
                CircleAvatar(
                  backgroundColor: AppColors.buttonBackground,
                  radius: 24,
                  child: IconButton(
                    icon: authProvider.currentUser?.profileImageUrl != null
                      ? ClipOval(
                          child: Image.network(
                            authProvider.currentUser!.profileImageUrl!,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.person,
                              color: AppColors.mainText,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.person,
                          color: AppColors.mainText,
                        ),
                    onPressed: () {
                      Navigator.pushNamed(context, AppRouter.accountRoute);
                    },
                  ),
                ),
              ],
            ),
          ),
          
          // Category selection and add marker button - adjusted position
          Positioned(
            top: MediaQuery.of(context).padding.top + 80, // Below search bar
            left: 16,
            right: 16,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: _isAddingMarker ? 70 : 0,
              child: _isAddingMarker
                  ? Card(
                      color: Colors.black87,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Select marker category:',
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: locationProvider.markerCategories
                                    .map((category) => Padding(
                                          padding: const EdgeInsets.only(right: 8.0),
                                          child: ChoiceChip(
                                            label: Text(category),
                                            selected: locationProvider.selectedMarkerCategory == category,
                                            onSelected: (selected) {
                                              if (selected) {
                                                locationProvider.setMarkerCategory(category);
                                              }
                                            },
                                            backgroundColor: AppColors.buttonBackground,
                                            selectedColor: _getCategoryColor(category),
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          
          // Bottom control panel - using transparent background with blur
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Add Marker Button
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _isAddingMarker = !_isAddingMarker;
                          });
                          
                          // Show instructions
                          if (_isAddingMarker) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Tap anywhere on the map to add a marker')),
                            );
                          }
                        },
                        icon: Icon(_isAddingMarker ? Icons.close : Icons.add_location_alt, 
                              color: _isAddingMarker ? Colors.white : AppColors.mainText),
                        label: Text(_isAddingMarker ? 'Cancel' : 'Add Marker'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isAddingMarker ? Colors.redAccent : AppColors.buttonBackground,
                          foregroundColor: _isAddingMarker ? Colors.white : AppColors.mainText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),

                    // Button row - reports and emergency
                    Row(
                      children: [
                        // Regular Report Button
                        Expanded(
                          child: Container(
                            height: 48,
                            margin: const EdgeInsets.only(right: 8),
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.pushNamed(context, AppRouter.suspiciousReportRoute),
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
                        
                        // Emergency Report Button - with long press to call police
                        Expanded(
                          child: Container(
                            height: 48,
                            margin: const EdgeInsets.only(left: 8),
                            child: GestureDetector(
                              onLongPressStart: (_) {
                                setState(() {
                                  _isEmergencyButtonPressed = true;
                                });
                                // Start timer for 3 seconds
                                _emergencyPressTimer = Timer(const Duration(seconds: 3), () {
                                  _callEmergencyServices();
                                });
                              },
                              onLongPressEnd: (_) {
                                setState(() {
                                  _isEmergencyButtonPressed = false;
                                });
                                // Cancel timer if released before 3 seconds
                                _emergencyPressTimer?.cancel();
                              },
                              child: ElevatedButton.icon(
                                onPressed: () => Navigator.pushNamed(context, AppRouter.emergencyReportRoute),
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
            ),
          ),
        ],
      ),
*/
      // Add floating map control button for centering on current location
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: AppColors.buttonBackground,
        onPressed: () {
          // Re-center the map to current location
          locationProvider.getCurrentLocation();
        },
        child: const Icon(Icons.my_location, color: AppColors.mainText),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
    );
  }
  
  /// Get color for category
  Color _getCategoryColor(String category) {
    switch (category) {
      case 'emergency':
        return Colors.red;
      case 'suspicious':
        return Colors.orange;
      case 'resolved':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }
}
