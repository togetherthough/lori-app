import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/widgets/emergency_type_option.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

class EmergencyReportScreen extends StatefulWidget {
  const EmergencyReportScreen({super.key});

  @override
  State<EmergencyReportScreen> createState() => _EmergencyReportScreenState();
}

class _EmergencyReportScreenState extends State<EmergencyReportScreen> {
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _selectedEmergencyType = '';
  String _selectedPersonRole = '';
  String _selectedAgency = '';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);

    // Set current location as default
    _locationController.text =
        'Near ${locationProvider.latitude.toStringAsFixed(4)}, ${locationProvider.longitude.toStringAsFixed(4)}';
    _timeController.text = "Right Now";
  }

  @override
  void dispose() {
    _locationController.dispose();
    _timeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Emergency'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // General Details section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'General Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Emergency Type grid
                  const Text(
                    'Emergency Type',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Emergency type options in a grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    childAspectRatio: 1.2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      EmergencyTypeOption(
                        icon: Icons.local_fire_department,
                        label: 'Fire',
                        isSelected: _selectedEmergencyType == 'Fire',
                        onTap: () => _selectEmergencyType('Fire'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.medical_services,
                        label: 'Medical',
                        isSelected: _selectedEmergencyType == 'Medical',
                        onTap: () => _selectEmergencyType('Medical'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.security,
                        label: 'Crime',
                        isSelected: _selectedEmergencyType == 'Crime',
                        onTap: () => _selectEmergencyType('Crime'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.car_crash,
                        label: 'Crash',
                        isSelected: _selectedEmergencyType == 'Crash',
                        onTap: () => _selectEmergencyType('Crash'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.warning_amber,
                        label: 'Other',
                        isSelected: _selectedEmergencyType == 'Other',
                        onTap: () => _selectEmergencyType('Other'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),

            // Location Details section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Location Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      hintText: 'e.g., 123 Main St, Apt 4B',
                      prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.secondaryText),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),

            // Time of Event section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Time of Event',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _timeController,
                    decoration: const InputDecoration(
                      hintText: 'e.g., 10 minutes ago, 2:30 PM',
                      prefixIcon: Icon(Icons.access_time, color: AppColors.secondaryText),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),

            // Event Description section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Event Description',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Please provide as much detail as possible.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      hintText: 'Describe the event or person',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 5,
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),

            // Involved Person Role section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Involved Person Role',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Person role options in a grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 2.0,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      EmergencyTypeOption(
                        icon: Icons.personal_injury,
                        label: 'Victim',
                        isSelected: _selectedPersonRole == 'Victim',
                        onTap: () => _selectPersonRole('Victim'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.remove_red_eye,
                        label: 'Witness',
                        isSelected: _selectedPersonRole == 'Witness',
                        onTap: () => _selectPersonRole('Witness'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.people_outline,
                        label: 'Other',
                        isSelected: _selectedPersonRole == 'Other',
                        onTap: () => _selectPersonRole('Other'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Route Report To section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Route Report To',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select the appropriate agency to route your report',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Agency options in a grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 2.0,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      EmergencyTypeOption(
                        icon: Icons.local_police,
                        label: 'Police',
                        isSelected: _selectedAgency == 'Police',
                        onTap: () => _selectAgency('Police'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.local_fire_department,
                        label: 'Fire Dept',
                        isSelected: _selectedAgency == 'Fire Dept',
                        onTap: () => _selectAgency('Fire Dept'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.medical_services,
                        label: 'Ambulance',
                        isSelected: _selectedAgency == 'Ambulance',
                        onTap: () => _selectAgency('Ambulance'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.support_agent,
                        label: 'City Services',
                        isSelected: _selectedAgency == 'City Services',
                        onTap: () => _selectAgency('City Services'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Submit button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitEmergencyReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emergency,
                    foregroundColor: Colors.white,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Submit Emergency Report'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // _buildAgencyOption method removed as it's now replaced with EmergencyTypeOption

  void _selectEmergencyType(String type) {
    setState(() {
      _selectedEmergencyType = type;
    });
  }

  void _selectPersonRole(String role) {
    setState(() {
      _selectedPersonRole = role;
    });
  }

  void _selectAgency(String agency) {
    setState(() {
      _selectedAgency = agency;
    });
  }

  void _submitEmergencyReport() async {
    if (_selectedEmergencyType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an emergency type')),
      );
      return;
    }

    if (_descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a description')),
      );
      return;
    }

    if (_selectedPersonRole.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the role of the person involved')),
      );
      return;
    }

    if (_selectedAgency.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an agency to report to')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    // Debugging print statements to see the exact values being sent
    debugPrint('--- Submitting Emergency Report ---');
    debugPrint('Person Involved: [$_selectedPersonRole]');
    debugPrint('Report To: [$_selectedAgency]');
    debugPrint('------------------------------------');

    try {
      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
      final reportProvider = Provider.of<ReportProvider>(context, listen: false);

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final newReport = Report(
        id: const Uuid().v4(),
        type: ReportType.emergency,
        title: 'Emergency',
        description: _descriptionController.text,
        location: _locationController.text,
        timestamp: DateTime.now(),
        status: ReportStatus.pending,
        categories: [_selectedEmergencyType],
        incidentLatitude: locationProvider.latitude,
        incidentLongitude: locationProvider.longitude,
        personInvolved: _selectedPersonRole,
        reportTo: _selectedAgency,
        additionalDetails: {
          'emergency_type': _selectedEmergencyType,
          'filing_latitude': position.latitude,
          'filing_longitude': position.longitude,
        },
      );

      final submittedReport = await reportProvider.submitReport(newReport);

      if (mounted) {
        if (submittedReport != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Emergency report submitted successfully'),
              backgroundColor: AppColors.emergency,
            ),
          );

          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to submit report. Please try again.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('An unexpected error occurred: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}
