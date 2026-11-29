import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../viewmodels/study_viewmodel.dart';
import '../widgets/goal_setting_dialog.dart';
import '../../domain/models/daily_goal.dart';
import '../../domain/models/study_session.dart';
import 'streak_page.dart';
import 'history_page.dart';
import 'progress_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _progressAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudyViewModel>().loadDashboardData().then((_) {
        _animationController.forward(from: 0);
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: SafeArea(
          child: Consumer<StudyViewModel>(
            builder: (context, viewModel, child) {
              if (viewModel.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              return RefreshIndicator(
                onRefresh: () async {
                  await viewModel.loadDashboardData();
                  _animationController.forward(from: 0);
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(context, viewModel),
                          const SizedBox(height: 24),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth > 600) {
                                return Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: _buildGoalCard(context, viewModel)),
                                        const SizedBox(width: 20),
                                        Expanded(child: _buildStreakCard(context, viewModel)),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    _buildRecommendationCard(viewModel),
                                  ],
                                );
                              }
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildGoalCard(context, viewModel),
                                  const SizedBox(height: 20),
                                  _buildStreakCard(context, viewModel),
                                  const SizedBox(height: 20),
                                  _buildRecommendationCard(viewModel),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, StudyViewModel vm) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vm.greeting,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.5,
                ),
              ),
              const Text(
                'Hôm nay bạn muốn học gì nào?',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
              ),
            ],
          ),
        ),
        Row(
          children: [
            _buildAppBarAction(
              icon: Icons.bar_chart_rounded,
              tooltip: 'Thống kê',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProgressPage())),
            ),
            const SizedBox(width: 12),
            _buildAppBarAction(
              icon: Icons.history_rounded,
              tooltip: 'Lịch sử',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryPage())),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAppBarAction({required IconData icon, required String tooltip, required VoidCallback onTap}) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE8EDF5)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: IconButton(
          icon: Icon(icon, color: const Color(0xFF4F46E5), size: 24),
          onPressed: onTap,
        ),
      ),
    );
  }

  Widget _buildGoalCard(BuildContext context, StudyViewModel viewModel) {
    final progress = viewModel.dailyProgress;
    if (progress == null) return const SizedBox.shrink();

    final unit = progress.type == GoalType.sessions ? 'bài' : 'phút';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFF4F46E5).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Mục tiêu ngày', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              InkWell(
                onTap: () => GoalSettingDialog.show(
                  context,
                  initialGoal: DailyGoal(type: progress.type, value: progress.target),
                  onSave: (type, value) => viewModel.updateGoal(type, value),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                  child: const Text('Thay đổi', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                height: 120,
                width: 120,
                child: AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, child) => CircularProgressIndicator(
                    value: _progressAnimation.value * progress.percentage,
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    color: Colors.white,
                  ),
                ),
              ),
              Column(
                children: [
                  Text('${(progress.percentage * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                  Text('${progress.current} / ${progress.target} $unit', style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            progress.percentage >= 1.0 ? 'Tuyệt vời! Đã hoàn thành ✅' : 'Cố gắng lên, sắp đạt mục tiêu rồi!',
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(BuildContext context, StudyViewModel viewModel) {
    final streak = viewModel.streakInfo;
    final now = DateTime.now();
    
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StreakPage())),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8EDF5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(color: Color(0xFFFFF7ED), shape: BoxShape.circle),
                  child: const Icon(Icons.local_fire_department, color: Color(0xFFEA580C), size: 32),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${streak?.currentStreak ?? 0} Ngày', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF1E293B))),
                    const Text('Chuỗi học tập', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (index) {
                final day = now.subtract(Duration(days: 6 - index));
                final isLearned = viewModel.sessions.any((s) => s.completedAt.year == day.year && s.completedAt.month == day.month && s.completedAt.day == day.day);
                final isToday = index == 6;

                return Column(
                  children: [
                    Text(['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'][day.weekday - 1],
                      style: TextStyle(fontSize: 10, fontWeight: isToday ? FontWeight.bold : FontWeight.normal, color: isToday ? const Color(0xFF4F46E5) : const Color(0xFF94A3B8))),
                    const SizedBox(height: 6),
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        color: isLearned ? const Color(0xFFEA580C) : (isToday ? const Color(0xFFF1F5F9) : Colors.transparent),
                        shape: BoxShape.circle,
                        border: isLearned ? null : Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: isLearned ? const Icon(Icons.check, color: Colors.white, size: 16) : (isToday ? Container(width: 8, height: 8, margin: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Color(0xFFCBD5E1), shape: BoxShape.circle)) : null),
                    ),
                  ],
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.emoji_events_outlined, size: 16, color: Color(0xFFF59E0B)),
                const SizedBox(width: 6),
                Text('Kỷ lục: ${streak?.longestStreak ?? 0} ngày', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationCard(StudyViewModel viewModel) {
    if (viewModel.recommendedLessons.isEmpty) return const SizedBox.shrink();
    final lesson = viewModel.recommendedLessons.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 12),
          child: Text('Gợi ý tiếp theo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.auto_stories, color: Color(0xFF4F46E5), size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF1E293B))),
                        const SizedBox(height: 4),
                        Text(lesson.description, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _buildTag('10 phút', Icons.timer_outlined),
                      const SizedBox(width: 8),
                      _buildTag('Cơ bản', Icons.bar_chart_outlined),
                    ],
                  ),
                  FilledButton(
                    onPressed: () async {
                      final newSession = StudySession(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        lessonName: lesson.title,
                        durationMinutes: 10,
                        score: 8.5,
                        completedAt: DateTime.now(),
                      );
                      await viewModel.repository.addStudySession(newSession);
                      await viewModel.loadDashboardData();
                    },
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF4F46E5), padding: const EdgeInsets.symmetric(horizontal: 16)),
                    child: Row(
                      children: [
                        Text(lesson.isInProgress ? 'Tiếp tục' : 'Học ngay', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        const Icon(Icons.play_arrow_rounded, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTag(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF94A3B8)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
