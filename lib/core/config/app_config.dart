import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String _ipKey = 'server_ip';
  static String _serverIp = '192.168.2.10'; // IP Laptop của bạn (Nhập lại trên App khi đổi mạng)

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _serverIp = prefs.getString(_ipKey) ?? '192.168.2.10';
  }

  static String get baseUrl {
    return 'http://$_serverIp:8080/api/devices';
  }

  static String get currentIp => _serverIp;

  static Future<void> setServerIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ipKey, ip);
    _serverIp = ip;
  }
}
