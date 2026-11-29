
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/habit_model.dart';
import '../../data/models/study_session_model.dart';
import '../../data/repositories/habit_repository.dart';

class HabitProvider extends ChangeNotifier {
  final HabitRepository _repository;

  HabitProvider(this._repository);

  Timer? _timer;

  int _remainingSeconds = 1800;
  int _selectedMinutes = 30;

  bool _isRunning = false;
  bool _isSavingSession = false;
  bool _disposed = false;
  bool _isRestoring = false;
  bool _isLoadingHistory = false;

  int _studiedMinutesToday = 0;
  int _studiedMinutesThisWeek = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;

  Map<DateTime, int> _studiedMinutesByDay = {};

  List<HabitModel> _habits = [];

  // ==================== STUDY HISTORY ====================

  List<StudySessionModel> _sessions = [];

  List<StudySessionModel> get sessions =>
      List.unmodifiable(_sessions);

  List<StudySessionModel> get completedSessions =>
      List.unmodifiable(
        _sessions.where((session) => session.isCompleted),
      );

  bool get isLoadingHistory => _isLoadingHistory;

  int get totalStudyMinutes => _sessions
      .where((session) => session.isCompleted)
      .fold(
        0,
        (total, session) => total + session.durationMinutes,
      );

  int get totalCompletedSessions => _sessions
      .where((session) => session.isCompleted)
      .length;

  // ==================== GENERAL GETTERS ====================

  List<HabitModel> get habits => List.unmodifiable(_habits);

  Map<DateTime, int> get studiedMinutesByDay =>
      Map.unmodifiable(_studiedMinutesByDay);

  DateTime? _sessionStartedAt;
  DateTime? _timerEndsAt;

  int get remainingSeconds => _remainingSeconds;
  int get selectedMinutes => _selectedMinutes;

  bool get isRunning => _isRunning;
  bool get isSavingSession => _isSavingSession;

  int get studiedMinutesToday => _studiedMinutesToday;
  int get studiedMinutesThisWeek => _studiedMinutesThisWeek;

  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  String get formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  // ==================== RESTORE TIMER ====================

  Future<void> restoreTimerState() async {
    if (_isRestoring || _disposed) return;

    _isRestoring = true;

    try {
      final state = await _repository.getTimerState();

      if (_disposed) return;
      if (state == null) return;

      final minutes = state['selectedMinutes'];
      final remaining = state['remainingSeconds'];

      if (minutes is! int ||
          remaining is! int ||
          ![30, 45, 60].contains(minutes)) {
        await _repository.clearTimerState();
        return;
      }

      _selectedMinutes = minutes;
      _remainingSeconds = remaining.clamp(0, minutes * 60);

      final startedAtString = state['sessionStartedAt'];
      final endsAtString = state['timerEndsAt'];

      _sessionStartedAt = startedAtString is String
          ? DateTime.tryParse(startedAtString)
          : null;

      _timerEndsAt = endsAtString is String
          ? DateTime.tryParse(endsAtString)
          : null;

      final wasRunning = state['wasRunning'] == true;

      if (_sessionStartedAt == null) {
        _remainingSeconds = _selectedMinutes * 60;
        _timerEndsAt = null;

        await _repository.clearTimerState();

        _safeNotify();
        return;
      }

      if (wasRunning && _timerEndsAt != null) {
        final difference = _timerEndsAt!
            .difference(DateTime.now())
            .inMilliseconds;

        if (difference <= 0) {
          _remainingSeconds = 0;
          _isRunning = false;

          await _saveCompletedSession();
          return;
        }

        _remainingSeconds = (difference + 999) ~/ 1000;
      }

      _isRunning = false;
      _timerEndsAt = null;

      await _saveCurrentTimerState(wasRunning: false);

      _safeNotify();
    } catch (error) {
      debugPrint('Error restoring timer: $error');
    } finally {
      _isRestoring = false;
    }
  }

  // ==================== SAVE TIMER STATE ====================

  Future<void> _saveCurrentTimerState({
    required bool wasRunning,
  }) async {
    await _repository.saveTimerState(
      selectedMinutes: _selectedMinutes,
      remainingSeconds: _remainingSeconds,
      wasRunning: wasRunning,
      sessionStartedAt: _sessionStartedAt,
      timerEndsAt: _timerEndsAt,
    );
  }

  // ==================== HABIT MANAGEMENT ====================

  Future<void> loadHabits() async {
    try {
      final habits = await _repository.getHabits();

      if (_disposed) return;

      _habits = habits;
      _safeNotify();
    } catch (error) {
      debugPrint('Error loading habits: $error');
    }
  }

  Future<void> saveHabit(HabitModel habit) async {
    try {
      await _repository.saveHabit(habit);
      await loadHabits();
    } catch (error) {
      debugPrint('Error saving habit: $error');
    }
  }

  // ==================== STUDY HISTORY ====================

  // Tải lịch sử phiên học.
  Future<void> loadSessionHistory() async {
    if (_disposed) return;

    _isLoadingHistory = true;
    _safeNotify();

    try {
      final sessions = await _repository.getSessionHistory();

      if (_disposed) return;

      _sessions = sessions;

    } catch (error) {
      debugPrint('Error loading session history: $error');
    } finally {
      _isLoadingHistory = false;
      _safeNotify();
    }
  }

  // Lọc lịch sử theo thói quen.
  List<StudySessionModel> getSessionsByHabit(String habitId) {
    return List.unmodifiable(
      _sessions.where(
        (session) => session.habitId == habitId,
      ),
    );
  }

  // Lấy phiên học theo ngày.
  List<StudySessionModel> getSessionsByDate(DateTime date) {
    return List.unmodifiable(
      _sessions.where((session) {
        final startedAt = session.startedAt;

        return startedAt.year == date.year &&
            startedAt.month == date.month &&
            startedAt.day == date.day;
      }),
    );
  }

  // Tìm kiếm lịch sử theo tên thói quen.
  List<StudySessionModel> searchSessionHistory(String keyword) {
    final query = keyword.trim().toLowerCase();

    if (query.isEmpty) {
      return List.unmodifiable(_sessions);
    }

    return List.unmodifiable(
      _sessions.where((session) {
        return session.habitName.toLowerCase().contains(query);
      }),
    );
  }

  // Xóa một phiên học.
  Future<void> deleteStudySession(String sessionId) async {
    try {
      await _repository.deleteSession(sessionId);

      if (_disposed) return;

      await loadSessionHistory();
      await loadStatistics();

      debugPrint('Study session deleted: $sessionId');
    } catch (error) {
      debugPrint('Error deleting study session: $error');
    }
  }

  // Xóa toàn bộ lịch sử.
  Future<void> clearStudyHistory() async {
    try {
      await _repository.clearSessionHistory();

      if (_disposed) return;

      _sessions = [];

      await loadStatistics();

      _safeNotify();

      debugPrint('Study history cleared.');
    } catch (error) {
      debugPrint('Error clearing study history: $error');
    }
  }

  // ==================== STATISTICS ====================

  Future<void> loadStatistics() async {
    try {
      final sessions = await _repository.getSessions();

      if (_disposed) return;

      final now = DateTime.now();

      final today = DateTime.utc(
        now.year,
        now.month,
        now.day,
      );

      final startOfWeek = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(
        Duration(days: now.weekday - 1),
      );

      final completedSessions = sessions.where((session) {
        return session.isCompleted &&
            !session.startedAt.isAfter(now);
      }).toList();

      // STUDY TIME TODAY

      _studiedMinutesToday = completedSessions
          .where((session) {
            final date = session.startedAt;

            return date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
          })
          .fold(
            0,
            (sum, session) => sum + session.durationMinutes,
          );

      // STUDY TIME THIS WEEK

      _studiedMinutesThisWeek = completedSessions
          .where((session) {
            final date = session.startedAt;

            return !date.isBefore(startOfWeek);
          })
          .fold(
            0,
            (sum, session) => sum + session.durationMinutes,
          );

      // STUDY MINUTES BY DAY - LAST 7 DAYS

      final Map<DateTime, int> weeklyData = {};

      for (int i = 6; i >= 0; i--) {
        final date = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: i));

        weeklyData[date] = 0;
      }

      for (final session in completedSessions) {
        final date = session.startedAt;

        final studyDate = DateTime(
          date.year,
          date.month,
          date.day,
        );

        if (weeklyData.containsKey(studyDate)) {
          weeklyData[studyDate] =
              weeklyData[studyDate]! + session.durationMinutes;
        }
      }

      _studiedMinutesByDay = weeklyData;

      // STUDY DAYS

      final Set<DateTime> studyDays = completedSessions.map((session) {
        final date = session.startedAt;

        return DateTime.utc(
          date.year,
          date.month,
          date.day,
        );
      }).toSet();

      // CURRENT STREAK

      _currentStreak = 0;

      final hasStudiedToday = studyDays.contains(today);

      var checkDate = hasStudiedToday
          ? today
          : today.subtract(const Duration(days: 1));

      while (studyDays.contains(checkDate)) {
        _currentStreak++;

        checkDate = checkDate.subtract(
          const Duration(days: 1),
        );
      }

      // BEST STREAK

      _bestStreak = 0;

      if (studyDays.isNotEmpty) {
        final sortedDays = studyDays.toList()..sort();

        int currentBest = 1;
        int longestStreak = 1;

        for (int i = 1; i < sortedDays.length; i++) {
          final previousDate = sortedDays[i - 1];
          final currentDate = sortedDays[i];

          final difference = currentDate
              .difference(previousDate)
              .inDays;

          if (difference == 1) {
            currentBest++;
          } else {
            currentBest = 1;
          }

          if (currentBest > longestStreak) {
            longestStreak = currentBest;
          }
        }

        _bestStreak = longestStreak;
      }

      _safeNotify();

      debugPrint('Current streak: $_currentStreak');
      debugPrint('Best streak: $_bestStreak');
      debugPrint('Weekly chart: $_studiedMinutesByDay');
    } catch (error) {
      debugPrint('Error loading statistics: $error');
    }
  }

  // ==================== SELECT DURATION ====================

  void selectDuration(int minutes) {
    if (_isRunning ||
        _isSavingSession ||
        _sessionStartedAt != null ||
        ![30, 45, 60].contains(minutes)) {
      return;
    }

    _timer?.cancel();
    _timer = null;

    _selectedMinutes = minutes;
    _remainingSeconds = minutes * 60;

    _timerEndsAt = null;

    _safeNotify();

    _saveCurrentTimerState(wasRunning: false);
  }

  // ==================== START TIMER ====================

  void startTimer() {
    if (_isRunning ||
        _isSavingSession ||
        _remainingSeconds <= 0) {
      return;
    }

    _sessionStartedAt ??= DateTime.now();

    _isRunning = true;

    _timerEndsAt = DateTime.now().add(
      Duration(seconds: _remainingSeconds),
    );

    _safeNotify();

    _saveCurrentTimerState(wasRunning: true);

    _startTicker();
  }

  void _startTicker() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateRemainingTime(),
    );
  }

  void _updateRemainingTime() {
    if (!_isRunning || _timerEndsAt == null) return;

    final difference = _timerEndsAt!
        .difference(DateTime.now())
        .inMilliseconds;

    if (difference <= 0) {
      _remainingSeconds = 0;
      _completeTimer();
      return;
    }

    _remainingSeconds = (difference + 999) ~/ 1000;

    _safeNotify();
  }

  // ==================== PAUSE TIMER ====================

  void pauseTimer() {
    if (!_isRunning) return;

    if (_timerEndsAt != null) {
      final difference = _timerEndsAt!
          .difference(DateTime.now())
          .inMilliseconds;

      _remainingSeconds = difference <= 0
          ? 0
          : (difference + 999) ~/ 1000;
    }

    _timer?.cancel();
    _timer = null;

    _timerEndsAt = null;
    _isRunning = false;

    if (_remainingSeconds <= 0) {
      _completeTimer();
      return;
    }

    _safeNotify();

    _saveCurrentTimerState(wasRunning: false);
  }

  // ==================== RESUME TIMER ====================

  void resumeTimer() {
    if (_isRunning ||
        _remainingSeconds <= 0 ||
        _isSavingSession) {
      return;
    }

    startTimer();
  }

  // ==================== RESET TIMER ====================

  void resetTimer() {
    if (_isSavingSession) return;

    _timer?.cancel();
    _timer = null;

    _isRunning = false;
    _remainingSeconds = _selectedMinutes * 60;

    _sessionStartedAt = null;
    _timerEndsAt = null;

    _safeNotify();

    _repository.clearTimerState();
  }

  // ==================== COMPLETE TIMER ====================

  void _completeTimer() {
    if (_isSavingSession) return;

    _timer?.cancel();
    _timer = null;

    _isRunning = false;
    _remainingSeconds = 0;
    _timerEndsAt = null;

    _safeNotify();

    _saveCompletedSession();
  }

  // ==================== SAVE COMPLETED SESSION ====================

  Future<void> _saveCompletedSession() async {
    if (_isSavingSession) return;

    final startedAt = _sessionStartedAt;

    if (startedAt == null) return;

    final duration = _selectedMinutes;

    _isSavingSession = true;
    _safeNotify();

    try {
      final session = StudySessionModel(
        id: startedAt.microsecondsSinceEpoch.toString(),
        startedAt: startedAt,
        durationMinutes: duration,
        isCompleted: true,
      );

      await _repository.saveSession(session);

      _sessionStartedAt = null;

      await _repository.clearTimerState();

      // CẬP NHẬT LỊCH SỬ
      await loadSessionHistory();

      // CẬP NHẬT THỐNG KÊ
      await loadStatistics();

      debugPrint('Study session saved successfully.');
    } catch (error) {
      debugPrint('Error saving study session: $error');
    } finally {
      _isSavingSession = false;
      _safeNotify();
    }
  }

  // ==================== DISPOSE ====================

  @override
  void dispose() {
    _disposed = true;

    _timer?.cancel();
    _timer = null;

    super.dispose();
  }
}
