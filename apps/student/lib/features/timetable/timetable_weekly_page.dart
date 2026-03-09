import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class TimetableWeeklyPage extends StatelessWidget {
  const TimetableWeeklyPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock Data for Weekly Timetable
    final timeSlots = ['09:00', '10:00', '11:00', '12:00', '01:00', '02:00', '03:00'];
    final days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
    
    // Mock Schedule Data: dayIndex -> { timeIndex -> Subject }
    final schedule = {
      0: {0: 'Math', 1: 'Phy', 2: 'Chem', 4: 'Lab', 5: 'Lab'}, // Mon
      1: {0: 'CS', 1: 'Math', 2: 'Eng', 4: 'Sports'}, // Tue
      2: {0: 'Phy', 1: 'Chem', 2: 'CS', 4: 'Lib'}, // Wed
      3: {0: 'Math', 1: 'CS', 2: 'Seminar', 4: 'Club'}, // Thu
      4: {0: 'Chem', 1: 'Phy', 2: 'Eng', 4: 'Mentoring'}, // Fri
      5: {0: 'Extra', 1: 'Extra'}, // Sat
    };

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                _buildClassInfo(),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    padding: const EdgeInsets.all(16),
                    physics: const BouncingScrollPhysics(),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: GlassContainer(
                        borderRadius: BorderRadius.circular(20),
                        padding: const EdgeInsets.all(16),
                        child: Table(
                          defaultColumnWidth: const FixedColumnWidth(100),
                          border: TableBorder.all(color: Colors.white10),
                          children: [
                            // Header Row (Times)
                            TableRow(
                              children: [
                                _buildHeaderCell('DAY / TIME'),
                                ...timeSlots.map((t) => _buildHeaderCell(t)),
                              ],
                            ),
                            // Data Rows (Days)
                            ...List.generate(days.length, (dayIndex) {
                              return TableRow(
                                children: [
                                  _buildDayCell(days[dayIndex]),
                                  ...List.generate(timeSlots.length, (timeIndex) {
                                      final subject = schedule[dayIndex]?[timeIndex] ?? '-';
                                      return _buildSubjectCell(subject);
                                  }),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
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
          Text('WEEKLY SCHEDULE', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildClassInfo() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.neonCyan.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(Icons.meeting_room, 'Room 304', 'Classroom'),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildInfoItem(Icons.person, 'Dr. Roberts', 'Class Mentor'),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.neonCyan, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 10)),
          ],
        ),
      ],
    );
  }

  Widget _buildHeaderCell(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: AppTheme.neonPurple.withOpacity(0.2),
      child: Text(text, style: const TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center),
    );
  }

  Widget _buildDayCell(String text) {
     return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white10,
      child: Center(child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
    );
  }

  Widget _buildSubjectCell(String text) {
    final isBreak = text == '-';
    return Container(
      height: 50,
      padding: const EdgeInsets.all(8),
      child: Center(
        child: isBreak 
          ? const Icon(Icons.remove, color: Colors.white10, size: 12)
          : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.neonCyan.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
            ),
            child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11), textAlign: TextAlign.center),
          ),
      ),
    );
  }
}
