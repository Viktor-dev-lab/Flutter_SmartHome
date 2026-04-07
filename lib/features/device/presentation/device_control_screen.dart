import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'dart:math' as math;
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../../core/theme/app_colors.dart';
import '../../../core/config/app_config.dart';

class DeviceControlScreen extends StatefulWidget {
  const DeviceControlScreen({super.key});

  @override
  State<DeviceControlScreen> createState() => _DeviceControlScreenState();
}

class _DeviceControlScreenState extends State<DeviceControlScreen> {
  bool _isOn = false;
  double _colorValue = 0.3; // 0.0 (warm) to 1.0 (cool)
  double _brightness = 0.85; // 85%
  String? _deviceId;
  String _deviceName = "Smart Lamp";
  bool _initialized = false;

  String get backendApiUrl => AppConfig.baseUrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null) {
        _deviceId = args['id'] ?? args['name']; // Fallback for provisioning args
        _deviceName = args['name'] ?? 'Smart Lamp';
        _isOn = args['status'] ?? false;
      }
      _initialized = true;
    }
  }

  Future<void> _toggleDevice(bool newState) async {
    if (_deviceId == null) return;
    
    // Optimistic update
    setState(() {
      _isOn = newState;
    });

    try {
      final response = await http.post(
        Uri.parse('$backendApiUrl/$_deviceId/control'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"command": newState ? "ON" : "OFF"}),
      ).timeout(const Duration(seconds: 3));
      
      if (response.statusCode != 200) {
        throw Exception("Server returned ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Error controlling device: $e");
      // Revert if API fails
      if (mounted) {
        setState(() {
          _isOn = !newState;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to control device. MQTT online?')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Control Device',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.moreVertical, color: AppColors.textPrimary),
            onPressed: () {},
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Device header row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Row(
                children: [
                   Container(
                     padding: const EdgeInsets.all(12),
                     decoration: const BoxDecoration(
                       color: Colors.white,
                       shape: BoxShape.circle,
                     ),
                     child: const Icon(LucideIcons.lightbulb, color: AppColors.primary),
                   ),
                   const SizedBox(width: 16),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(
                           _deviceName,
                           style: GoogleFonts.poppins(
                             fontSize: 18,
                             fontWeight: FontWeight.bold,
                             color: AppColors.textPrimary,
                           ),
                         ),
                         Text(
                           'Living Room',
                           style: GoogleFonts.poppins(
                             fontSize: 12,
                             color: AppColors.textSecondary,
                           ),
                         ),
                       ],
                     ),
                   ),
                   Switch(
                     value: _isOn,
                     onChanged: (val) => _toggleDevice(val),
                     activeColor: Colors.white,
                     activeTrackColor: AppColors.primary,
                   )
                ],
              ),
            ),
            
            // Tab Buttons
            Padding(
               padding: const EdgeInsets.symmetric(horizontal: 24.0),
               child: Container(
                 height: 48,
                 decoration: BoxDecoration(
                   color: AppColors.white,
                   borderRadius: BorderRadius.circular(8),
                   border: Border.all(color: AppColors.border),
                 ),
                 child: Row(
                   children: [
                     _buildTabKey('White', true),
                     _buildTabKey('Color', false),
                     _buildTabKey('Scene', false),
                   ],
                 ),
               ),
            ),

            const SizedBox(height: 50),

            // Arc Color Temperature Slider
            Center(
              child: SizedBox(
                width: 280,
                height: 250,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    GestureDetector(
                      onPanUpdate: (details) {
                        _updateArcValue(details.localPosition, const Size(280, 250));
                      },
                      onPanDown: (details) {
                        _updateArcValue(details.localPosition, const Size(280, 250));
                      },
                      child: CustomPaint(
                        size: const Size(280, 250),
                        painter: _ArcSliderPainter(_colorValue),
                      ),
                    ),
                    const Icon(LucideIcons.lightbulb, size: 80, color: AppColors.textPrimary),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Brightness Slider
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                children: [
                  const Icon(LucideIcons.sun, color: AppColors.textPrimary),
                  Expanded(
                    child: SliderTheme(
                       data: SliderTheme.of(context).copyWith(
                         activeTrackColor: AppColors.primary,
                         inactiveTrackColor: AppColors.primary.withOpacity(0.2),
                         thumbColor: Colors.white,
                         overlayColor: AppColors.primary.withOpacity(0.2),
                         trackHeight: 8.0,
                         thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12.0, elevation: 4.0),
                       ),
                       child: Slider(
                         value: _brightness,
                         onChanged: (val) => setState(() => _brightness = val),
                       ),
                    ),
                  ),
                  Text(
                    '${(_brightness * 100).toInt()}%',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Schedule Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(
                    'Schedule Automatic ON/OFF',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTabKey(String title, bool isSelected) {
    return Expanded(
      child: GestureDetector(
        onTap: () {},
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  void _updateArcValue(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = localPosition.dx - center.dx;
    final dy = localPosition.dy - center.dy;
    
    // Angle from center. At top it's -PI/2.
    double angle = math.atan2(dy, dx);
    
    // Convert angle to our 0.0 -> 1.0 range based on the arc (-4/5 PI to +4/5 PI)
    // -4/5 PI = top-left (0.0). +4/5 PI = top-right (1.0).
    // Arc angles logic removed to fix unused vars
    
    // Map atan2 (-PI to PI) where right occurs at 0, down at PI/2, left at PI or -PI, up at -PI/2
    // We want to map:
    // angle = 4/5 PI -> value = 0 (left)
    // angle = -PI/2 -> value = 0.5 (top)
    // angle = 1/5 PI -> value = 1.0 (right)
    
    // A simpler way: Rotate angle so bottom is 0
    double rotatedAngle = angle + math.pi / 2;
    if (rotatedAngle < 0) rotatedAngle += 2 * math.pi;
    
    // Now top is 0, right is PI/2, bottom is PI, left is 3/2 PI
    // Or we convert to degrees and map.
    // Or we convert to degrees and map.
    
    // Valid range: 234 degrees to 0 degrees to 126 degrees?
    // Let's use simple logic: Just use the X coordinate mostly for arc mapping if it's too jerky.
    // Real arc math from -216 deg to 36 deg:
    // We adjust atan2:
    double adjustedAngle = angle;
    if (adjustedAngle < -math.pi/2) adjustedAngle += 2 * math.pi; // map left side to positive
    
    // Now range is approx -math.pi/2 (top) to math.pi (bottom) ...
    // Let's just calculate a normalized value based on polar coordinate angle.
    // Let's just calculate a normalized value based on polar coordinate angle.
    // Map so left bottom is 0, right bottom is 1
    // Left bottom arc start is ~ 0.8 * PI
    // Right bottom arc end is ~ 0.2 * PI
    
    // Map so left bottom is 0, right bottom is 1
    // Reverse it if needed depending on calculation
    // Reverse it if needed depending on calculation
    // Simplification for smooth UI:
    // 1. Calculate angle from origin where top = 0.
    double angleFromTop = math.atan2(dx, -dy); // -PI to PI
    // 2. Map -126 deg to +126 deg as 0.0 to 1.0
    const maxAngle = 126.0 * math.pi / 180.0;
    double value = (angleFromTop + maxAngle) / (2 * maxAngle);
    
    value = value.clamp(0.0, 1.0);
    setState(() {
      _colorValue = value;
    });
  }
}

class _ArcSliderPainter extends CustomPainter {
  final double value;

  _ArcSliderPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 20;

    final startAngle = math.pi * 0.8; // 144 degrees
    final sweepAngle = math.pi * 1.4; // 252 degrees

    // Draw background track
    final Paint trackPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
      
    // Draw thick background inner path
    final Paint bgStroke = Paint()
       ..color = Colors.black.withOpacity(0.03)
       ..style = PaintingStyle.stroke
       ..strokeWidth = 30
       ..strokeCap = StrokeCap.round;

    final dashRect = Rect.fromCircle(center: center, radius: radius - 30);
    canvas.drawArc(dashRect, startAngle, sweepAngle, false, trackPaint);

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, sweepAngle, false, bgStroke);

    // Draw gradient arc
    final gradient = const SweepGradient(
      colors: [Color(0xFFFFD579), Color(0xFFE2E2E2), Color(0xFFBACBFF)],
      stops: [0.0, 0.5, 1.0],
      startAngle: math.pi * 0.8,
      endAngle: math.pi * 0.8 + math.pi * 1.4,
      transform: GradientRotation(-0.2 * math.pi),
    );

    final Paint gradientPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, gradientPaint);

    // Draw thumb
    final thumbAngle = startAngle + sweepAngle * value;
    final thumbPos = Offset(
      center.dx + radius * math.cos(thumbAngle),
      center.dy + radius * math.sin(thumbAngle),
    );

    final Paint thumbPaint = Paint()..color = Colors.white;
    final Paint thumbBorder = Paint()
      ..color = const Color(0xFFFFD579) // dynamically change or keep it distinct
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawCircle(thumbPos, 16, thumbPaint);
    canvas.drawCircle(thumbPos, 16, thumbBorder);
  }

  @override
  bool shouldRepaint(covariant _ArcSliderPainter oldDelegate) {
    return oldDelegate.value != value;
  }
}
