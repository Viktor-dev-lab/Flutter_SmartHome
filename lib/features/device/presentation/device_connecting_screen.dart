import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:esp_provisioning_ble/esp_provisioning_ble.dart';

import '../../../core/ble/ble_transport.dart';
import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';

class DeviceConnectingScreen extends StatefulWidget {
  const DeviceConnectingScreen({super.key});

  @override
  State<DeviceConnectingScreen> createState() => _DeviceConnectingScreenState();
}

class _DeviceConnectingScreenState extends State<DeviceConnectingScreen> with TickerProviderStateMixin {
  late AnimationController _spinController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  int _progress = 0;
  Timer? _timer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _fadeController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      _startProvisioning(args);
    }
  }

  Future<void> _startProvisioning(Map<String, dynamic>? args) async {
    if (args == null || !args.containsKey('name')) return;
    
    final deviceId = args['name'] as String;
    final pop = args['pop'] as String;
    final ssid = args['ssid'] as String?;
    final password = args['pwd'] as String?;

    if (ssid == null || password == null) return;

    try {
      if (mounted) setState(() { _progress = 10; });
      
      // 1. Scan for the device
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
      
      BluetoothDevice? targetDevice;
      final subscription = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          if (r.device.advName == deviceId || r.device.platformName == deviceId) {
            targetDevice = r.device;
            FlutterBluePlus.stopScan();
          }
        }
      });
      
      // Wait for scan to finish or device to be found
      await Future.delayed(const Duration(seconds: 10));
      await FlutterBluePlus.stopScan();
      subscription.cancel();

      if (targetDevice == null) {
        throw Exception("Device not found!");
      }

      if (mounted) setState(() { _progress = 30; });

      // 2. Connect
      final transport = BleTransport(targetDevice!);
      final connected = await transport.connect();
      if (!connected) throw Exception("Failed to connect BLE");

      if (mounted) setState(() { _progress = 40; });

      // 3. Initialize EspProv
      final prov = EspProv(
        transport: transport,
        security: Security1(pop: pop),
      );

      final sessionStatus = await prov.establishSession();
      if (sessionStatus != EstablishSessionStatus.connected) {
        throw Exception("Session failed: $sessionStatus");
      }

      if (mounted) setState(() { _progress = 60; });

      // 4. Send Wi-Fi Credentials
      await prov.sendWifiConfig(ssid: ssid, password: password);
      await prov.applyWifiConfig();

      if (mounted) setState(() { _progress = 80; });

      // 5. Wait for Wi-Fi connected state
      bool isWifiConnected = false;
      for (int i=0; i<15; i++) {
        await Future.delayed(const Duration(seconds: 2));
        final status = await prov.getStatus();
        if (status.state == WifiConnectionState.Connected) {
          isWifiConnected = true;
          break;
        } else if (status.state == WifiConnectionState.ConnectionFailed) {
          throw Exception("Wi-Fi error: ${status.failedReason}");
        }
      }

      if (!isWifiConnected) throw Exception("Timeout waiting for Wi-Fi to connect");

      if (mounted) setState(() { _progress = 95; });

      // 6. Push to backend
      await _registerDevice(args);

      if (mounted) {
        setState(() { _progress = 100; });
        Navigator.pushReplacementNamed(
          context, 
          AppRoutes.deviceConnected,
          arguments: args,
        );
      }

    } catch (e) {
      debugPrint("Provisioning Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _registerDevice(Map<String, dynamic>? args) async {
    // Example QR payload passed: {"ver":"v1","name":"PROV_LIGHT_221194","pop":"123456"}
    if (args == null || !args.containsKey('name')) return;
    
    final deviceId = args['name'] as String; // e.g. PROV_LIGHT_221194
    // Hardcode dummy API URL and ownerId for demo
    // User's Local IP
    final Uri url = Uri.parse(AppConfig.baseUrl);
    
    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "id": deviceId,          
          "name": "Đèn Cổng",
          "type": "Relay_Switch",
          "location": "Sân trước",
          "status": false,
          "isActive": false,
          "ownerId": 1
        }),
      ).timeout(const Duration(seconds: 3));
      debugPrint("API Response: ${response.statusCode} ${response.body}");
    } catch (e) {
      debugPrint("API Registration failed: $e. You might be using 10.0.2.2 on a physical device!");
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    _fadeController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Add Device',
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
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
            const SizedBox(height: 20),
            Text(
              'Connect to device',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.wifi, color: AppColors.primary, size: 14),
                      const SizedBox(width: 4),
                      const Icon(LucideIcons.bluetooth, color: AppColors.primary, size: 14),
                      const SizedBox(width: 8),
                      Text(
                        'Turn on your Wifi & Bluetooth to connect',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Device type indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 12),
                ),
                const SizedBox(width: 12),
                Text(
                  'Smart Lamp',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 40),

            // Circular progress indicator with bulb image
            SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Progress arc (static progress based on _progress)
                  CustomPaint(
                    size: const Size(260, 260),
                    painter: _ProgressArcPainter(_progress / 100.0),
                  ),
                  // Spinning blue accent arc
                  AnimatedBuilder(
                    animation: _spinController,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _spinController.value * 2 * math.pi,
                        child: CustomPaint(
                          size: const Size(260, 260),
                          painter: _SpinnerAccentPainter(),
                        ),
                      );
                    },
                  ),
                  // Bulb image
                  ClipOval(
                    child: Container(
                      width: 160,
                      height: 160,
                      color: Colors.white,
                      child: Image.network(
                        'https://m.media-amazon.com/images/I/51CbTFOzmlL._AC_UF894,1000_QL80_.jpg',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            LucideIcons.lightbulb,
                            size: 80,
                            color: AppColors.primary,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
            
            Text(
              'Connecting...',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$_progress%',
              style: GoogleFonts.poppins(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 32),
            
            Text(
              'Can\'t connect with your devices?',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                'Learn more',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
        ),
      ),
    );
  }
}

class _ProgressArcPainter extends CustomPainter {
  final double progress;
  _ProgressArcPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint bgPaint = Paint()
      ..color = const Color(0xFFEEEEEE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    final Paint fgPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Draw full grey circle background
    canvas.drawCircle(center, radius, bgPaint);

    // Draw progress arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressArcPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _SpinnerAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint fgPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // A thin accent arc that spins
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 0.4,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
