import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:fl_chart/fl_chart.dart';

class GradesAnalogPage extends StatefulWidget {
  const GradesAnalogPage({super.key});

  @override
  State<GradesAnalogPage> createState() => _GradesAnalogPageState();
}

class _GradesAnalogPageState extends State<GradesAnalogPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroChart(),
                        const SizedBox(height: 24),
                        _buildSubjectList(),
                        const SizedBox(height: 24),
                        _buildReEvalButton(),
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

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
          Text('ACADEMIC ANALYTICS', style: AppTheme.titleLarge.copyWith(fontSize: 20)),
        ],
      ),
    );
  }

  Widget _buildHeroChart() {
    return Hero(
      tag: 'grades_chart',
      child: GlassContainer(
        height: 350,
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        borderRadius: BorderRadius.circular(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('6-MONTH PERFORMANCE TRAJECTORY', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan)),
            const SizedBox(height: 24),
            Expanded(
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN'];
                          if (value.toInt() >= 0 && value.toInt() < months.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(months[value.toInt()], style: const TextStyle(color: Colors.white38, fontSize: 10)),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: const [
                        FlSpot(0, 3.2),
                        FlSpot(1, 3.5),
                        FlSpot(2, 3.4),
                        FlSpot(3, 3.8),
                        FlSpot(4, 3.9),
                        FlSpot(5, 4.0),
                      ],
                      isCurved: true,
                      color: AppTheme.neonCyan,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.neonCyan.withOpacity(0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectList() {
    final subjects = [
      {'name': 'Quantum Computing', 'score': '92%', 'grade': 'A+'},
      {'name': 'AI Ethics', 'score': '88%', 'grade': 'A'},
      {'name': 'Neural Networks', 'score': '76%', 'grade': 'B+'},
      {'name': 'Data Structures', 'score': '95%', 'grade': 'O'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SUBJECT BREAKDOWN', style: AppTheme.labelSmall.copyWith(letterSpacing: 1.5)),
        const SizedBox(height: 16),
        ...subjects.map((s) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s['name']!, style: AppTheme.bodyMedium.copyWith(color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('Score: ${s['score']}', style: AppTheme.labelSmall),
                  ],
                ),
                Text(s['grade']!, style: AppTheme.displayLarge.copyWith(color: AppTheme.neonGreen, fontSize: 24)),
              ],
            ),
          ),
        )).toList(),
      ],
    );
  }

  Widget _buildReEvalButton() {
    return SpringButton(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.pinkAccent, Colors.purpleAccent]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.pinkAccent.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: const Center(
          child: Text('REQUEST RE-EVALUATION', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
        ),
      ),
    );
  }
}
