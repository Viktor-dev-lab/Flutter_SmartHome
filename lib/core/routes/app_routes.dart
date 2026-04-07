import 'package:flutter/material.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/device/presentation/add_device_screen.dart';
import '../../features/device/presentation/scan_device_screen.dart';
import '../../features/device/presentation/pin_entry_screen.dart';
import '../../features/device/presentation/device_connecting_screen.dart';
import '../../features/device/presentation/device_connected_screen.dart';
import '../../features/device/presentation/device_control_screen.dart';

import '../../features/device/presentation/wifi_credentials_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String home = '/home';
  static const String addDevice = '/add_device';
  static const String scanDevice = '/scan_device';
  static const String pinEntry = '/pin_entry';
  static const String wifiCredentials = '/wifi_credentials';
  static const String deviceConnecting = '/device_connecting';
  static const String deviceConnected = '/device_connected';
  static const String deviceControl = '/device_control';

  static Map<String, WidgetBuilder> get routes => {
    splash: (context) => const SplashScreen(),
    login: (context) => const LoginScreen(),
    home: (context) => const HomeScreen(),
    addDevice: (context) => const AddDeviceScreen(),
    scanDevice: (context) => const ScanDeviceScreen(),
    pinEntry: (context) => const PinEntryScreen(),
    wifiCredentials: (context) => const WifiCredentialsScreen(),
    deviceConnecting: (context) => const DeviceConnectingScreen(),
    deviceConnected: (context) => const DeviceConnectedScreen(),
    deviceControl: (context) => const DeviceControlScreen(),
  };
}
