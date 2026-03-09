import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:table_calendar/table_calendar.dart';

class AttendanceAnalogPage extends StatefulWidget {
  const AttendanceAnalogPage({super.key});

  @override
  State<AttendanceAnalogPage> createState() => _AttendanceAnalogPageState();
}

class _AttendanceAnalogPageState extends State<AttendanceAnalogPage> {
  final List<Map<String, dynamic>> _attendedClasses = [
    {'subject': 'Mathematics', 'time': '09:00 AM', 'status': 'Present', 'topic': 'Calculus II'},
    {'subject': 'CS Fundamentals', 'time': '10:30 AM', 'status': 'Present', 'topic': 'Binary Trees'},
    {'subject': 'Physics Lab', 'time': '02:00 PM', 'status': 'Absent', 'topic': 'Optics Experiment'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCalendar(),
                        const SizedBox(height: 24),
                        _buildPredictor(),
                         const SizedBox(height: 32),
                        Text('TODAY\'S ATTENDANCE', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 1.5)),
                        const SizedBox(height: 16),
                        _buildClassList(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(
            onTap: () => Navigator.pop(context),
            child: GlassContainer(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Text('SMART ATTENDANCE', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2025, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: DateTime.now(),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
              rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
            ),
            calendarStyle: const CalendarStyle(
              defaultTextStyle: TextStyle(color: Colors.white),
              weekendTextStyle: TextStyle(color: Colors.white60),
              todayDecoration: BoxDecoration(color: AppTheme.neonCyan, shape: BoxShape.circle),
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, date, events) {
                 if (date.day % 3 == 0) {
                   return Positioned(bottom: 1, child: _buildDot(Colors.redAccent)); 
                 } else if (date.weekday != 6 && date.weekday != 7) {
                    return Positioned(bottom: 1, child: _buildDot(AppTheme.neonGreen)); 
                 }
                 return null;
              },
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLegendItem(AppTheme.neonGreen, 'Present'),
              _buildLegendItem(Colors.redAccent, 'Absent'),
              _buildLegendItem(Colors.white38, 'Holiday'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8, height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildPredictor() {
    return GlassContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: AppTheme.neonPurple),
              const SizedBox(width: 12),
              Text('AI ANALYST', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonPurple)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'You can skip 2 more classes and remain above 75%.',
            style: AppTheme.titleLarge.copyWith(fontSize: 18),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: 0.78,
            backgroundColor: Colors.white10,
            color: AppTheme.neonGreen,
            borderRadius: BorderRadius.circular(10),
            minHeight: 8,
          ),
          const SizedBox(height: 8),
          const Text('Current: 78%', style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildClassList() {
    return Column(
      children: _attendedClasses.map((item) {
        final isPresent = item['status'] == 'Present';
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassContainer(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isPresent ? AppTheme.neonGreen.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPresent ? Icons.check : Icons.close,
                    color: isPresent ? AppTheme.neonGreen : Colors.red,
                    size: 20
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['subject'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(item['topic'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(item['time'], style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                     Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isPresent ? AppTheme.neonGreen.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(item['status'], style: TextStyle(color: isPresent ? AppTheme.neonGreen : Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
