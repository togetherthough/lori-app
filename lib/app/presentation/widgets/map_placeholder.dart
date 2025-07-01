import 'package:flutter/material.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';

/// A placeholder widget that simulates a map view
/// In a real application, this would be replaced with a Google Maps widget
class MapPlaceholder extends StatelessWidget {
  final double latitude;
  final double longitude;
  final List<Map<String, dynamic>>? markers;
  
  const MapPlaceholder({
    super.key,
    this.latitude = 37.7749,
    this.longitude = -122.4194,
    this.markers,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xFF1E1E1E),
      child: Stack(
        children: [
          // Grid background
          CustomPaint(
            size: Size.infinite,
            painter: GridPainter(),
          ),
          
          // Display markers if provided
          if (markers != null)
            ...markers!.map((marker) => _buildMarker(
                  context,
                  _normalizeCoordinate(marker['latitude'], latitude - 0.02, latitude + 0.02),
                  _normalizeCoordinate(marker['longitude'], longitude - 0.02, longitude + 0.02),
                  _getMarkerColor(marker['type'] as String?),
                )).toList(),
          
          // Current location marker
          Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to normalize coordinates to relative position on the map
  double _normalizeCoordinate(double value, double min, double max) {
    if (min >= max) return 0.5; // Default to center if invalid range
    double normalized = (value - min) / (max - min);
    return normalized.clamp(0.0, 1.0); // Ensure value is between 0 and 1
  }
  
  // Helper method to determine marker color based on type
  Color _getMarkerColor(String? type) {
    if (type == null) return AppColors.mapMarker;
    
    switch (type) {
      case 'emergency':
        return Colors.red;
      case 'suspicious':
        return Colors.orange;
      case 'resolved':
        return Colors.green;
      default:
        return AppColors.mapMarker;
    }
  }
  
  // Build a marker at the specified position
  Widget _buildMarker(BuildContext context, double relativeY, double relativeX, Color color) {
    return Positioned(
      top: relativeY * MediaQuery.of(context).size.height,
      left: relativeX * MediaQuery.of(context).size.width,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color.withOpacity(0.7),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
      ),
    );
  }
}

/// Custom painter to draw a grid pattern simulating a map
class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.2)
      ..strokeWidth = 1;
    
    // Draw vertical lines
    for (double i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    
    // Draw horizontal lines
    for (double i = 0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
