
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/study_session_model.dart';
import '../../data/repositories/habit_repository.dart';

class HabitProvider extends ChangeNotifier {
  final HabitRepository _repository;

  HabitProvider(this._repository);

  Timer? _timer;

  int _remainingSeconds = 1800;
  int _selectedMinutes = 30;
  bool _isRunning = false;

  int _studiedMinutesToday = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;

  DateTime? _sessionStartedAt;

  int get remainingSeconds => _remainingSeconds;
  int get selectedMinutes => _selectedMinutes;
  bool get isRunning => _isRunning;

  int get studiedMinutesToday => _studiedMinutesToday;
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  String get formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> loadStatistics() async {
    final sessions = await _repository.getSessions();

    final completedSessions = sessions
        .where((session) => session.isCompleted)
        .toList();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _studiedMinutesToday = completedSessions
        .where((session) {
          final date = session.startedAt;

          return date.year == today.year &&
              date.month == today.month &&
              date.day == today.day;
        })
        .fold(
          0,
          (sum, session) => sum + session.durationMinutes,
        );

    final studyDays = completedSessions.map((session) {
      final date = session.startedAt;
      return DateTime(date.year, date.month, date.day);
    }).toSet();

    // Current streak.
    _currentStreak = 0;

    var checkDate = today;

    if (!studyDays.contains(checkDate)) {
      checkDate = today.subtract(const Duration(days: 1));
    }

    while (studyDays.contains(checkDate)) {
      _currentStreak++;

      checkDate = checkDate.subtract(
        const Duration(days: 1),
      );
    }

    // Best streak.
    _bestStreak = 0;

    final sortedDays = studyDays.toList()..sort();

    var streak = 0;
    DateTime? previousDate;

    for (final date in sortedDays) {
      if (previousDate != null &&
          date.difference(previousDate).inDays == 1) {
        streak++;
      } else {
        streak = 1;
      }

      if (streak > _bestStreak) {
        _bestStreak = streak;
      }

      previousDate = date;
    }

    notifyListeners();
  }

  void selectDuration(int minutes) {
    if (_isRunning ||
        ![30, 45, 60].contains(minutes)) {
      return;
    }

    _timer?.cancel();
    _timer = null;

    _selectedMinutes = minutes;
    _remainingSeconds = minutes * 60;
    _sessionStartedAt = null;

    notifyListeners();
  }

  void startTimer() {
    if (_isRunning || _remainingSeconds <= 0) return;

    // Chỉ ghi nhận thời điểm bắt đầu ở lần chạy đầu tiên.
    // Khi tiếp tục sau tạm dừng sẽ giữ nguyên thời điểm ban đầu.
    _sessionStartedAt ??= DateTime.now();

    _isRunning = true;
    notifyListeners();

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (_remainingSeconds > 1) {
          _remainingSeconds--;
          notifyListeners();
        } else {
          _remainingSeconds = 0;

          timer.cancel();
          _timer = null;
          _isRunning = false;

          _saveCompletedSession();
        }
      },
    );
  }

  void pauseTimer() {
    if (!_isRunning) return;

    _timer?.cancel();
    _timer = null;

    _isRunning = false;

    notifyListeners();
  }

  void resumeTimer() {
    if (_isRunning || _remainingSeconds <= 0) return;

    startTimer();
  }

  void resetTimer() {
    _timer?.cancel();
    _timer = null;

    _isRunning = false;
    _remainingSeconds = _selectedMinutes * 60;
    _sessionStartedAt = null;

    notifyListeners();
  }

  Future<void> _saveCompletedSession() async {
    final startedAt = _sessionStartedAt ?? DateTime.now();

    try {
      await _repository.saveSession(
        StudySessionModel(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          startedAt: startedAt,
          durationMinutes: _selectedMinutes,
          isCompleted: true,
        ),
      );

      _sessionStartedAt = null;

      await loadStatistics();
    } catch (error) {
      debugPrint('Error saving study session: $error');
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
