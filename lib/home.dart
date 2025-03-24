import 'package:flutter/material.dart';
import 'camera_page.dart'; // import file camera_page.dart

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  // Hàm điều hướng đến trang camera
  void _openCamera(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CameraPage()),
    );
  }

  // Hàm ví dụ để điều hướng đến các chức năng khác nhau (chưa cài đặt trang cụ thể)
  void _openCalendar(BuildContext context) {
    print("Mở lịch");
    // TODO: Navigator.push(... CalendarPage())
  }

  void _openManagement(BuildContext context) {
    print("Mở danh sách thành viên");
    // TODO: Navigator.push(... ManagementPage())
  }

  void _openChatBox(BuildContext context) {
    print("Mở chat box");
    // TODO: Navigator.push(... ChatPage())
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Không dùng appBar mặc định mà tự thiết kế vùng đầu
      body: Column(
        children: [
          // Vùng trên (Header) với nền màu xanh
          Container(
            color: const Color(0xFFB2D8B2), // Chọn màu xanh nhạt tương tự ảnh
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Ảnh đại diện người dùng
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: AssetImage('assets/images/user_avatar.png'),
                    // hoặc NetworkImage(...) nếu ảnh từ link
                  ),
                  const SizedBox(width: 12),

                  // Tên người dùng và gói dịch vụ
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          "Tên người dùng",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Gói miễn phí",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Icon người dùng (profile) ở góc phải
                  IconButton(
                    icon: const Icon(Icons.person),
                    onPressed: () {
                      print("Mở hồ sơ");
                      // TODO: Navigator.push(... ProfilePage())
                    },
                  ),
                  // Icon cài đặt (settings) ở góc phải
                  IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: () {
                      print("Mở cài đặt");
                      // TODO: Navigator.push(... SettingsPage())
                    },
                  ),
                ],
              ),
            ),
          ),

          // Vùng thân (body) màu trắng, hiển thị 4 khung
          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: GridView.count(
                crossAxisCount: 2,      // Số cột
                crossAxisSpacing: 16,   // Khoảng cách ngang
                mainAxisSpacing: 16,    // Khoảng cách dọc
                children: [
                  // Khung 1: Skin analysis (Camera)
                  GestureDetector(
                    onTap: () => _openCamera(context),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.camera_alt,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Skin analysis",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Khung 2: Bookings (Calendar)
                  GestureDetector(
                    onTap: () => _openCalendar(context),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.calendar_today,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Đặt chỗ",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Khung 3: Management (Members)
                  GestureDetector(
                    onTap: () => _openManagement(context),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.group,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Quản lý",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Khung 4: Assistant (Chat box)
                  GestureDetector(
                    onTap: () => _openChatBox(context),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.support_agent,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Trợ lý AI ",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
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
