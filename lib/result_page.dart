import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class ResultPage extends StatelessWidget {
  final String imagePath;

  const ResultPage({Key? key, required this.imagePath}) : super(key: key);

  // Hàm gửi ảnh đến API và nhận kết quả dự đoán
  Future<Map<String, dynamic>?> _predict() async {
    var uri = Uri.parse('https://9478-118-69-183-126.ngrok-free.app/predict');
    var request = http.MultipartRequest('POST', uri);
    request.files.add(await http.MultipartFile.fromPath('image', imagePath));
    try {
      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var data = json.decode(responseData);
        // Lấy ra kết quả dự đoán và gợi ý sản phẩm từ API
        Map<String, dynamic> preds = Map<String, dynamic>.from(data['predictions']);
        // Sắp xếp và lọc dự đoán có xác suất > 10%
        var sortedEntries = preds.entries.toList()
          ..sort((a, b) => (b.value as num).compareTo(a.value as num));
        var filtered = Map<String, dynamic>.fromEntries(
            sortedEntries.where((entry) => (entry.value as num) > 0.10));
        return {
          'predictions': filtered,
          'recommendations': data['recommendations'],
          'topCondition': sortedEntries.first.key, // Lấy skin condition có xác suất cao nhất
        };
      } else {
        print('Error: ${response.statusCode}');
        return null;
      }
    } catch (error) {
      print('Error uploading image: $error');
      return null;
    }
  }

  // Hàm mở liên kết sản phẩm bằng url_launcher
  Future<void> _openProductLink(String url) async {
    if (await canLaunch(url)) {
      await launch(url);
    } else {
      print('Could not launch $url');
    }
  }

  // Hàm xây dựng thông tin chẩn đoán
  Widget _buildDiagnosisCard(Map<String, dynamic> predictions) {
    String topCondition = predictions['topCondition'];
    Map<String, dynamic> preds = Map<String, dynamic>.from(predictions['predictions']);

    // Tạo danh sách các đặc điểm của làn da
    List<String> skinProperties = [];
    if (topCondition == 'Dry skin') {
      skinProperties = ['Low moisture', 'Rough texture'];
    } else if (topCondition == 'Oily skin') {
      skinProperties = ['Excess sebum', 'Shiny appearance'];
    } else if (topCondition == 'Acne') {
      skinProperties = ['Inflammation', 'Bacterial infection'];
    } else {
      skinProperties = ['Kết cấu không đồng đều', 'Thay đồi màu sắc trên da mặt'];
    }

    // Tạo mô tả và giải pháp cho từng loại da
    String description = '';
    String solution = '';

    if (topCondition == 'Dry skin') {
      description = 'Dry skin occurs when the moisture on your skin is not sufficient enough, which can be caused by unbalanced diet, staying up late, etc.';
      solution = 'To resolve this issue, the best approach is to provide a fair amount of moisture on your face by washing your face with fresh water and using moisturizers or any cosmetics with low chemical proportions.';
    } else if (topCondition == 'Oily skin') {
      description = 'Oily skin is caused by overactive sebaceous glands producing too much sebum, which can be due to genetics, hormonal changes, or environmental factors.';
      solution = 'To manage oily skin, use a gentle cleanser twice daily, apply oil-free moisturizers, and consider products with salicylic acid or niacinamide.';
    } else {
      description = 'Tình trạng da đã được xác định có thể được cải thiện bằng cách chăm sóc da và điều trị thích hợp.';
      solution = 'Chúng tôi khuyên bạn nên tham khảo ý kiến bác sĩ da liễu và sử dụng các sản phẩm chăm sóc da phù hợp với nhu cầu cụ thể của bạn.';
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dựa trên ảnh chụp màn hình của bạn, tôi đã phát hiện và chẩn đoán được đặc tính da của bạn:',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            ...skinProperties.map((property) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Text('+ ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(property),
                ],
              ),
            )),
            const SizedBox(height: 16),
            Text(description, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
            Text(solution, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  // Hàm xây dựng danh sách sản phẩm được đề xuất
  Widget _buildRecommendationsSection(Map<String, dynamic> predictions) {
    String topCondition = predictions['topCondition'];
    Map<String, dynamic> recommendations = Map<String, dynamic>.from(predictions['recommendations']);
    List<dynamic> recs = recommendations[topCondition] ?? [];

    if (recs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16.0),
          child: Text(
            'Sản phẩm đề xuất.',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        ...recs.map((product) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _openProductLink(product['product_link']),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.network(
                      product['product_image'],
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product['product_name'] ?? 'Tên sản phẩm.',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          product['product_description'] ??
                              'Khu vực để thông báo thông tin và hướng dẫn sửa dụng sản phẩm.',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        )).toList(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis Result'),
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _predict(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Prediction failed or no data.'));
          }
          final predictions = snapshot.data!;
          String topCondition = predictions['topCondition'];

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: Colors.green.shade100,
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          image: DecorationImage(
                            image: FileImage(File(imagePath)),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Tình trạng da mặt: $topCondition!',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDiagnosisCard(predictions),
                      _buildRecommendationsSection(predictions),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}