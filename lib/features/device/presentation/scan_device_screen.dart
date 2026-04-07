import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';

class ScanDeviceScreen extends StatefulWidget {
  const ScanDeviceScreen({super.key});

  @override
  State<ScanDeviceScreen> createState() => _ScanDeviceScreenState();
}

class _ScanDeviceScreenState extends State<ScanDeviceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanlineController;
  late Animation<double> _scanlineAnim;
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _scanlineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scanlineAnim = Tween<double>(begin: 0, end: 1).animate(_scanlineController);
  }

  @override
  void dispose() {
    _scanlineController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;
    
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final String? code = barcodes.first.rawValue;
      if (code != null) {
        _isProcessing = true;
        _scannerController.stop();
        _handleQRCode(code);
      }
    }
  }

  void _handleQRCode(String qrData) {
    try {
      // Expected format: {"ver":"v1","name":"PROV_LIGHT_221194","pop":"123456"}
      final Map<String, dynamic> data = jsonDecode(qrData);
      
      if (data.containsKey('name') && data.containsKey('pop')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Detected device: ${data['name']}')),
        );
        
        // Pass the QR data to the wifi credentials screen
        Navigator.pushReplacementNamed(
          context, 
          AppRoutes.wifiCredentials,
          arguments: data,
        );
      } else {
        throw FormatException('Missing required fields');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Invalid QR Code format'),
          backgroundColor: Colors.red,
        ),
      );
      // Resume scanning after failure
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
          _scannerController.start();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Live Camera Preview
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
            errorBuilder: (BuildContext context, MobileScannerException error) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Camera error: ${error.errorCode}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              );
            },
          ),

          // Overlay with scan window
          CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _ScanOverlayPainter(),
          ),

          // Animated scan line inside window
          AnimatedBuilder(
            animation: _scanlineAnim,
            builder: (context, child) {
              final screenW = MediaQuery.of(context).size.width;
              final screenH = MediaQuery.of(context).size.height;
              const double scanSize = 250;
              final double left = (screenW - scanSize) / 2;
              final double top = screenH / 2 - scanSize / 2 - 40;
              return Positioned(
                left: left + 4,
                top: top + _scanlineAnim.value * (scanSize - 8),
                child: Container(
                  width: scanSize - 8,
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0),
                        AppColors.primary,
                        AppColors.primary.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // UI Controls overlay
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(LucideIcons.x, color: Colors.white, size: 24),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        'Scan Device',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.moreVertical, color: Colors.white, size: 24),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),
                Text(
                  "Point camera at the QR code",
                  style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14),
                ),
                const Spacer(flex: 3),

                // Bottom hint
                Text(
                  "Can't scan the QR code?",
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.white),
                ),
                const SizedBox(height: 16),

                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacementNamed(context, AppRoutes.pinEntry);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 40),
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: Center(
                      child: Text(
                        'Enter setup code manually',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // Bottom controls
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildControlButton(LucideIcons.image, () {}),
                      // Capture button (dummy)
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 3),
                        ),
                        child: Center(
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      _buildControlButton(
                        Icons.flash_on, 
                        () => _scannerController.toggleTorch(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.2),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _ScanOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double scanSize = 250;
    final double left = (size.width - scanSize) / 2;
    final double top = size.height / 2 - scanSize / 2 - 40;
    final Rect scanRect = Rect.fromLTWH(left, top, scanSize, scanSize);

    // Dark overlay
    final Paint overlayPaint = Paint()..color = Colors.black.withOpacity(0.6);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(12))),
      ),
      overlayPaint,
    );

    // Corner brackets
    final Paint cornerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const double cornerLen = 24.0;

    // TL
    canvas.drawLine(Offset(left, top + cornerLen), Offset(left, top + 10), cornerPaint);
    canvas.drawLine(Offset(left + 10, top), Offset(left + cornerLen, top), cornerPaint);
    // TR
    canvas.drawLine(Offset(left + scanSize, top + cornerLen), Offset(left + scanSize, top + 10), cornerPaint);
    canvas.drawLine(Offset(left + scanSize - cornerLen, top), Offset(left + scanSize - 10, top), cornerPaint);
    // BL
    canvas.drawLine(Offset(left, top + scanSize - cornerLen), Offset(left, top + scanSize - 10), cornerPaint);
    canvas.drawLine(Offset(left + 10, top + scanSize), Offset(left + cornerLen, top + scanSize), cornerPaint);
    // BR
    canvas.drawLine(Offset(left + scanSize, top + scanSize - cornerLen), Offset(left + scanSize, top + scanSize - 10), cornerPaint);
    canvas.drawLine(Offset(left + scanSize - cornerLen, top + scanSize), Offset(left + scanSize - 10, top + scanSize), cornerPaint);
  }

  @override
  bool shouldRepaint(_ScanOverlayPainter oldDelegate) => false;
}
