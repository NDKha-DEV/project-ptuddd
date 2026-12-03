import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../viewmodels/study_viewmodel.dart';
import '../../domain/models/weekly_stat.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  int _weeksCount = 4;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Thống kê tiến độ'),
        centerTitle: true,
      ),
      body: Consumer<StudyViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.weeklyStats.isEmpty) {
            return _buildEmptyState();
          }

          final allStats = viewModel.weeklyStats.toList()..sort((a, b) => b.startOfWeek.compareTo(a.startOfWeek));
          final displayedStats = allStats.take(_weeksCount).toList().reversed.toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryHeader(displayedStats.last),
                const SizedBox(height: 24),
                _buildFilter(),
                const SizedBox(height: 16),
                _buildChartCard(
                  title: 'Điểm trung bình theo tuần',
                  subtitle: 'Thang điểm 10.0',
                  chart: _buildScoreChart(displayedStats),
                ),
                const SizedBox(height: 20),
                _buildChartCard(
                  title: 'Thời gian luyện tập',
                  subtitle: 'Đơn vị: phút',
                  chart: _buildDurationChart(displayedStats),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryHeader(WeeklyStat lastWeek) {
    final avgPerDay = lastWeek.totalDurationMinutes / 7;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF4F46E5),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Tổng quan tuần này',
            style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildHeaderItem('Điểm TB', lastWeek.averageScore.toStringAsFixed(1), '10.0'),
              Container(width: 1, height: 40, color: Colors.white24),
              _buildHeaderItem('Tổng phút', lastWeek.totalDurationMinutes.toString(), 'phút'),
              Container(width: 1, height: 40, color: Colors.white24),
              _buildHeaderItem('TB/Ngày', avgPerDay.toStringAsFixed(0), 'phút'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderItem(String label, String value, String unit) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildChartCard({required String title, required String subtitle, required Widget chart}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          const SizedBox(height: 24),
          chart,
        ],
      ),
    );
  }

  Widget _buildFilter() {
    return Center(
      child: SegmentedButton<int>(
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.white,
          selectedBackgroundColor: const Color(0xFFEEF2FF),
          selectedForegroundColor: const Color(0xFF4F46E5),
          side: const BorderSide(color: Color(0xFFE8EDF5)),
        ),
        segments: const [
          ButtonSegment(value: 4, label: Text('4 tuần', style: TextStyle(fontSize: 13))),
          ButtonSegment(value: 8, label: Text('8 tuần', style: TextStyle(fontSize: 13))),
        ],
        selected: {_weeksCount},
        onSelectionChanged: (newSelection) {
          setState(() => _weeksCount = newSelection.first);
        },
      ),
    );
  }

  Widget _buildScoreChart(List<WeeklyStat> stats) {
    return AspectRatio(
      aspectRatio: 1.7,
      child: LineChart(
        LineChartData(
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (touchedSpot) => const Color(0xFF1E293B),
              getTooltipItems: (spots) => spots.map((s) => LineTooltipItem(
                '${s.y.toStringAsFixed(1)}',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              )).toList(),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withOpacity(0.1), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 2.5,
                reservedSize: 30,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  int index = value.toInt();
                  if (index >= 0 && index < stats.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        DateFormat('dd/MM').format(stats[index].startOfWeek),
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: stats.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.averageScore)).toList(),
              isCurved: true,
              color: const Color(0xFF4F46E5),
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [const Color(0xFF4F46E5).withOpacity(0.2), const Color(0xFF4F46E5).withOpacity(0)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          minY: 0,
          maxY: 10,
          clipData: const FlClipData.all(),
        ),
      ),
    );
  }

  Widget _buildDurationChart(List<WeeklyStat> stats) {
    final maxVal = stats.map((e) => e.totalDurationMinutes).fold(0, (max, e) => e > max ? e : max);
    final maxY = ((maxVal / 50).ceil() * 50).toDouble() + 50;

    return AspectRatio(
      aspectRatio: 1.7,
      child: BarChart(
        BarChartData(
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (group) => const Color(0xFF1E293B),
              getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                '${rod.toY.round()} phút',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 100,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  int index = value.toInt();
                  if (index >= 0 && index < stats.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        DateFormat('dd/MM').format(stats[index].startOfWeek),
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: stats.asMap().entries.map((e) => BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.totalDurationMinutes.toDouble(),
                color: const Color(0xFFF59E0B),
                width: 16,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: maxY,
                  color: const Color(0xFFF1F5F9),
                ),
              ),
            ],
          )).toList(),
          maxY: maxY,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart_rounded, size: 80, color: Color(0xFFCBD5E1)),
          SizedBox(height: 16),
          Text('Chưa có dữ liệu học tập', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF64748B))),
          SizedBox(height: 8),
          Text('Hãy hoàn thành bài học đầu tiên nhé!', style: TextStyle(color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }
}
