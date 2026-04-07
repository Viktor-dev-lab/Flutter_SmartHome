import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/config/app_config.dart';

String get backendApiUrl => AppConfig.baseUrl;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  
  List<dynamic> _devices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDevices();
  }

  Future<void> _fetchDevices() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse(backendApiUrl))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        setState(() {
          _devices = jsonDecode(utf8.decode(response.bodyBytes));
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching devices: $e. You might need to change 10.0.2.2 to your PC IP!");
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot connect to backend. Please check IP!')),
        );
      }
    }
  }

  Future<void> _toggleDevice(String id, bool newState) async {
    // Optimistic Update
    setState(() {
      final idx = _devices.indexWhere((d) => d['id'] == id);
      if (idx != -1) {
        _devices[idx]['status'] = newState;
      }
    });

    try {
      final response = await http.post(
        Uri.parse('$backendApiUrl/$id/control'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"command": newState ? "ON" : "OFF"}),
      ).timeout(const Duration(seconds: 3));
      
      if (response.statusCode != 200) {
        throw Exception("Server returned ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Error controlling device: $e");
      // Revert if API fails
      setState(() {
        final idx = _devices.indexWhere((d) => d['id'] == id);
        if (idx != -1) {
          _devices[idx]['status'] = !newState;
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to control device. MQTT online?')),
        );
      }
    }
  }

  void _showIpConfigDialog() {
    final TextEditingController ipController = TextEditingController(text: AppConfig.currentIp);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Cấu hình Server IP', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: ipController,
            decoration: const InputDecoration(
              hintText: 'Ví dụ: 192.168.1.15',
              labelText: 'IP Backend',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final newIp = ipController.text.trim();
                if (newIp.isNotEmpty) {
                  await AppConfig.setServerIp(newIp);
                  if (mounted) {
                    Navigator.pop(context);
                    _fetchDevices(); // reload data using new ip
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Đã kết nối IP mới: $newIp')),
                    );
                  }
                }
              },
              child: const Text('Lưu & Kết Nối'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Row(
          children: [
            Text(
              'My Home',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const Icon(LucideIcons.chevronDown, color: AppColors.textPrimary),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, color: AppColors.primary),
            onPressed: () => _fetchDevices(),
          ),
          IconButton(
            icon: const Icon(LucideIcons.settings, color: AppColors.textPrimary),
            onPressed: () {
              _showIpConfigDialog();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDevices,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                // Weather Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5C79FF), Color(0xFF3D5CFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('20°C', style: GoogleFonts.poppins(fontSize: 36, fontWeight: FontWeight.bold, color: AppColors.white)),
                          const SizedBox(height: 4),
                          Text('New York City, USA\nToday Cloudy', style: GoogleFonts.poppins(fontSize: 12, color: AppColors.white.withOpacity(0.9))),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(LucideIcons.wind, color: AppColors.white, size: 12),
                              const SizedBox(width: 4),
                              Text('AQI 92', style: GoogleFonts.poppins(fontSize: 10, color: AppColors.white)),
                              const SizedBox(width: 12),
                              const Icon(LucideIcons.droplets, color: AppColors.white, size: 12),
                              const SizedBox(width: 4),
                              Text('70.2%', style: GoogleFonts.poppins(fontSize: 10, color: AppColors.white)),
                            ],
                          )
                        ],
                      ),
                      const Icon(LucideIcons.cloudSun, color: AppColors.white, size: 80),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Category Cards
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildCategoryCard('Lightning', '12 lights', const Color(0xFFFDF6E3), const Color(0xFFFFA000), LucideIcons.lightbulb),
                      _buildCategoryCard('Cameras', '8 cameras', const Color(0xFFF3E5F5), const Color(0xFF8E24AA), LucideIcons.video),
                      _buildCategoryCard('Electrical', '6 devices', const Color(0xFFFBE9E7), const Color(0xFFE64A19), LucideIcons.plug),
                    ],
                  ),
                ),
                
                const SizedBox(height: 32),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'All Devices',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Icon(LucideIcons.moreVertical, color: AppColors.textPrimary),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All Rooms', true),
                      _buildFilterChip('Living Room', false),
                      _buildFilterChip('Bedroom', false),
                      _buildFilterChip('Kitchen', false),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Real Grid View for API Devices
                _isLoading 
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ))
                  : _devices.isEmpty 
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Text(
                            "Không có thiết bị nào.\nHãy nhấn (+) để thêm thiết bị.",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: _devices.length,
                        itemBuilder: (context, index) {
                          final device = _devices[index];
                          final title = device['name'] ?? 'Unknown';
                          final id = device['id'] ?? '';
                          final type = device['type'] ?? '';
                          final isOn = device['status'] ?? false;
                          
                          IconData iconData = LucideIcons.lightbulb;
                          if (type.toString().toLowerCase().contains('camera')) {
                            iconData = LucideIcons.camera;
                          } else if (type.toString().toLowerCase().contains('speaker')) {
                            iconData = LucideIcons.speaker;
                          }
                          
                          return _buildRealDeviceCard(id, title, iconData, true, isOn);
                        },
                      ),
                
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'voice',
            onPressed: () {},
            backgroundColor: AppColors.white,
            mini: true,
            child: const Icon(LucideIcons.mic, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'add',
            onPressed: () async {
              // Await adding device from scanner flow
              await Navigator.pushNamed(context, AppRoutes.addDevice);
              // Refresh devices upon returning!
              _fetchDevices();
            },
            backgroundColor: AppColors.primary,
            child: const Icon(LucideIcons.plus, color: AppColors.white),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(LucideIcons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.checkSquare), label: 'Smart'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.barChart2), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.user), label: 'Account'),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: isSelected ? AppColors.white : AppColors.textPrimary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildCategoryCard(String title, String subtitle, Color bgColor, Color iconColor, IconData icon) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildRealDeviceCard(String id, String title, IconData icon, bool isWifi, bool isOn) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context, 
          AppRoutes.deviceControl,
          arguments: {
            'id': id,
            'name': title,
            'status': isOn,
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(isOn ? 0.1 : 0),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: isOn ? AppColors.primary : AppColors.textSecondary, size: 28),
                Switch(
                  value: isOn,
                  onChanged: (val) {
                    _toggleDevice(id, val);
                  },
                  activeColor: Colors.white,
                  activeTrackColor: AppColors.primary,
                )
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isWifi ? LucideIcons.wifi : LucideIcons.bluetooth,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isWifi ? 'Wi-Fi' : 'Bluetooth',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
