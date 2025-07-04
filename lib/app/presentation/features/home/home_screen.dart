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


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Timer for tracking emergency button press duration
  Timer? _emergencyPressTimer;
  bool _isEmergencyButtonPressed = false;

  final TextEditingController _searchController = TextEditingController();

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
        );
      });
    });
  }

  // Debouncer for search typing
  Timer? _debounceTimer;
  
  // Search handler with debounce
  Future<void> _searchInMap(String query) async {
    if (query.trim().isEmpty) return;

    final locationProvider = Provider.of<LocationProvider>(context, listen: false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Searching...'), duration: Duration(seconds: 1)),
    );

    final success = await locationProvider.searchPlace(query);
    if (!success) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(locationProvider.error ?? 'Search failed')),
        );
      }
      return;
    }

    if (locationProvider.searchResults.length > 1 && context.mounted) {
      _showResultsSheet(locationProvider.searchResults);
    }
  }
  
  // Handle search input changes with debounce
  void _onSearchChanged(String query) {
    // Cancel any previous timer
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }
    
    // Set a new timer
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (query.trim().isNotEmpty) {
        final locationProvider = Provider.of<LocationProvider>(context, listen: false);
        locationProvider.searchPlace(query);
      }
    });
  }

  void _showResultsSheet(List<dynamic> results) {
    showModalBottomSheet(
      context: context,
      builder: (_) => ListView.builder(
        itemCount: results.length,
        itemBuilder: (context, index) {
          final prediction = results[index];
          
          // Check if this is a Map (from mock data) or AutocompletePrediction (from Places SDK)
          String title;
          String subtitle;
          
          if (prediction is Map<String, dynamic>) {
            // Handle map format (for mock data)
            title = prediction['description'] ?? 'No description';
            subtitle = ''; // No secondary text available in our mock data
          } else {
            // Handle AutocompletePrediction objects (from Places SDK)
            // Check if fullText exists using safe access
            try {
              title = prediction?.fullText ?? 'No description';
              subtitle = prediction?.secondaryText ?? '';
            } catch (e) {
              // Fallback if properties don't exist
              title = 'Location result';
              subtitle = '';
            }
          }
          
          return ListTile(
            title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: subtitle.isNotEmpty ? Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis) : null,
            onTap: () {
              final provider = Provider.of<LocationProvider>(context, listen: false);
              
              // Handle both data types
              if (prediction is Map<String, dynamic>) {
                provider.selectSearchResult2(prediction);
              } else {
                try {
                  provider.selectSearchResult(prediction);
                } catch (e) {
                  // Fallback to using map-based API if the object format doesn't match
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Error accessing location details')),
                  );
                }
              }
              
              Navigator.pop(context);
              // Clear search field after selection
              _searchController.clear();
            },
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _emergencyPressTimer?.cancel();
    _debounceTimer?.cancel();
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
                    onMapCreated: locationProvider.onMapCreated,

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
                      onChanged: _onSearchChanged,
                      onSubmitted: _searchInMap,
                      textInputAction: TextInputAction.search,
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
          

          
          // Bottom control panel - removed transparent overlay
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.all(12),
              // Removed decoration with transparent background
              child: SingleChildScrollView(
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
    );
  }

}
