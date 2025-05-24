import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

const String baseUrl = 'https://severexe201-production.up.railway.app';

class Appointment {
  final int id;
  final int userId;
  final DateTime date;
  final String service;
  final String time;
  Appointment({required this.id, required this.userId, required this.date, required this.service, required this.time});
}

class BookingPage extends StatefulWidget {
  final int userId;
  const BookingPage({Key? key, required this.userId}) : super(key: key);
  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  DateTime _focused = DateTime.now();
  DateTime? _selected;
  CalendarFormat _format = CalendarFormat.month;
  List<Appointment> _allAppts = [];
  final Map<DateTime, List<Appointment>> _apptMap = {};

  final List<String> services = ['Khám da', 'Điều trị mụn', 'Chăm sóc'];
  final List<String> times = ['9:00', '10:30', '13:00', '14:30', '16:00'];
  String? _selService;
  String? _selTime;

  @override
  void initState() {
    super.initState();
    _fetchAppointments();
  }

  Future<void> _fetchAppointments() async {
    final res = await http.get(Uri.parse('$baseUrl/appointments'));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List;
      _allAppts = data.map((e) => Appointment(
        id: e['id'],
        userId: e['user_id'],
        date: DateTime.parse(e['date']),
        service: e['service'],
        time: e['time'],
      )).toList();
      _buildMap();
    }
  }

  void _buildMap() {
    _apptMap.clear();
    for (var a in _allAppts.where((e) => e.userId == widget.userId)) {
      final d = DateTime(a.date.year, a.date.month, a.date.day);
      _apptMap.putIfAbsent(d, () => []).add(a);
    }
    setState(() {});
  }

  List<Appointment> _getAppointments(DateTime day) {
    return _apptMap[DateTime(day.year, day.month, day.day)] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đặt chỗ'),
        backgroundColor: const Color(0xFFcde9cc),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Month'),
                  selected: _format == CalendarFormat.month,
                  onSelected: (_) => setState(() => _format = CalendarFormat.month),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('2 weeks'),
                  selected: _format == CalendarFormat.twoWeeks,
                  onSelected: (_) => setState(() => _format = CalendarFormat.twoWeeks),
                ),
              ],
            ),
          ),
          Expanded(
            child: TableCalendar<Appointment>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focused,
              selectedDayPredicate: (d) => isSameDay(_selected, d),
              calendarFormat: _format,
              eventLoader: _getAppointments,
              onDaySelected: (sel, foc) {
                setState(() {
                  _selected = sel;
                  _focused = foc;
                });
                _showBookingDialog(sel);
              },
              headerStyle: const HeaderStyle(titleCentered: true, formatButtonVisible: false),
              daysOfWeekHeight: 32,
              rowHeight: 52,
            ),
          ),
        ],
      ),
    );
  }

  void _showBookingDialog(DateTime day) {
    final dayAppts = _getAppointments(day);
    _selService = null;
    _selTime = null;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Lịch ngày ${day.day}/${day.month}/${day.year}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chọn dịch vụ:'),
                Wrap(
                  spacing: 8,
                  children: services.map((s) {
                    final idx = services.indexOf(s);
                    final color = [Colors.blue, Colors.green, Colors.purple][idx % 3];
                    return ChoiceChip(
                      avatar: _selService == s ? const Icon(Icons.check, color: Colors.white) : null,
                      label: Text(s, style: const TextStyle(color: Colors.white)),
                      selected: _selService == s,
                      selectedColor: color,
                      backgroundColor: color.withOpacity(0.4),
                      onSelected: (v) => setStateDialog(() => _selService = v ? s : null),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('Chọn giờ:'),
                Wrap(
                  spacing: 8,
                  children: times.map((t) {
                    return ChoiceChip(
                      avatar: _selTime == t ? const Icon(Icons.check, color: Colors.white) : null,
                      label: Text(t),
                      selected: _selTime == t,
                      selectedColor: Colors.grey[600],
                      backgroundColor: Colors.grey[300]!,
                      onSelected: (v) => setStateDialog(() => _selTime = v ? t : null),
                    );
                  }).toList(),
                ),
                const Divider(height: 24),
                const Text('Lịch đã đặt:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...dayAppts.map((a) => ListTile(
                  title: Text('${a.service} - ${a.time}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () async {
                      await http.delete(Uri.parse('$baseUrl/appointments/${a.id}'));
                      Navigator.pop(context);
                      _fetchAppointments();
                    },
                  ),
                )),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
            ElevatedButton(
              onPressed: (_selService != null && _selTime != null)
                  ? () async {
                await http.post(
                  Uri.parse('$baseUrl/appointments'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({
                    'user_id': widget.userId,
                    'date': '${day.toIso8601String().split('T').first}',
                    'service': _selService,
                    'time': _selTime,
                  }),
                );
                Navigator.pop(context);
                _fetchAppointments();
              }
                  : null,
              child: const Text('Thêm mới'),
            ),
          ],
        ),
      ),
    );
  }
}
