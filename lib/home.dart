// lib/home.dart

import 'package:flutter/material.dart';
import 'camera_page.dart';
import 'calendar_page.dart' as cal;
import 'management_page.dart';
import 'ai_assistant_page.dart';
import 'payment_menu_page.dart';

class HomePage extends StatelessWidget {
  final int userId;
  final String userName;

  const HomePage({
    Key? key,
    required this.userId,
    required this.userName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // HEADER
          SafeArea(
            child: Container(
              color: const Color(0xFFcde9cc),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  const CircleAvatar(radius: 24, backgroundColor: Colors.purple),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(userName,
                            style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text('Gói miễn phí',
                            style:
                            TextStyle(fontSize: 14, color: Colors.white70)),
                      ],
                    ),
                  ),
                  IconButton(
                      icon: const Icon(Icons.person, color: Colors.white),
                      onPressed: () {}),
                  IconButton(
                      icon: const Icon(Icons.settings, color: Colors.white),
                      onPressed: () {}),
                ],
              ),
            ),
          ),

          // GRID
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _HomeTile(
                    label: 'Skin analysis',
                    icon: Icons.camera_alt,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CameraPage()),
                      );
                    },
                  ),
                  _HomeTile(
                    label: 'Đặt chỗ',
                    icon: Icons.calendar_today,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => cal.BookingPage(userId: userId),
                        ),
                      );
                    },
                  ),
                  _HomeTile(
                    label: 'Quản lý',
                    icon: Icons.group,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ManagementPage()),
                      );
                    },
                  ),
                  _HomeTile(
                    label: 'Chax box',
                    icon: Icons.smart_toy,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                AIAssistantPage(userId: userId)),
                      );
                    },
                  ),
                  _HomeTile(
                    label: 'Thanh toán',
                    icon: Icons.payment,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const PaymentMenuPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _HomeTile({
    Key? key,
    required this.label,
    required this.icon,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: Colors.grey[700]),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}
