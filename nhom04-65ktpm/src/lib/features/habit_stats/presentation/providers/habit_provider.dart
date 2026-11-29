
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

  int _dailyGoalMinutes = 30;

  Map<DateTime, int> _studiedMinutesByDay = {};

  List<HabitModel> _habits = [];
  List<StudySessionModel> _sessions = [];

  DateTime? _sessionStartedAt;
  DateTime? _timerEndsAt;

  // ==================== GETTERS ====================

  List<HabitModel> get habits => List.unmodifiable(_habits);

  List<StudySessionModel> get sessions =>
      List.unmodifiable(_sessions);

  List<StudySessionModel> get completedSessions =>
      List.unmodifiable(
        _sessions.where((session) => session.isCompleted),
      );

  Map<DateTime, int> get studiedMinutesByDay =>
      Map.unmodifiable(_studiedMinutesByDay);

  int get remainingSeconds => _remainingSeconds;
  int get selectedMinutes => _selectedMinutes;

  bool get isRunning => _isRunning;
  bool get isSavingSession => _isSavingSession;
  bool get isLoadingHistory => _isLoadingHistory;

  int get studiedMinutesToday => _studiedMinutesToday;
  int get studiedMinutesThisWeek => _studiedMinutesThisWeek;

  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  int get dailyGoalMinutes => _dailyGoalMinutes;

  int get totalStudyMinutes => _sessions
      .where((session) => session.isCompleted)
      .fold<int>(
        0,
        (total, session) => total + session.durationMinutes,
      );

  int get totalCompletedSessions => _sessions
      .where((session) => session.isCompleted)
      .length;

  double get dailyGoalProgress {
    if (_dailyGoalMinutes <= 0) return 0;

    return (_studiedMinutesToday / _dailyGoalMinutes)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  int get remainingGoalMinutes {
    final remaining =
        _dailyGoalMinutes - _studiedMinutesToday;

    return remaining > 0 ? remaining : 0;
  }

  bool get isDailyGoalCompleted =>
      _studiedMinutesToday >= _dailyGoalMinutes;

  String get formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ==================== DAILY STUDY GOAL ====================

  Future<void> loadDailyStudyGoal() async {
    try {
      final goal = await _repository.getDailyStudyGoal();

      if (_disposed) return;

      _dailyGoalMinutes = goal;
      _safeNotify();
    } catch (error) {
      debugPrint('Error loading daily goal: $error');
    }
  }

  Future<void> setDailyStudyGoal(int minutes) async {
    if (minutes < 1 || minutes > 1440) return;

    try {
      await _repository.saveDailyStudyGoal(minutes);

      if (_disposed) return;

      _dailyGoalMinutes = minutes;
      _safeNotify();

      debugPrint('Daily goal updated: $minutes minutes');
    } catch (error) {
      debugPrint('Error saving daily goal: $error');
    }
  }

  // ==================== TIMER PERSISTENCE ====================

  Future<void> _saveCurrentTimerState({
    required bool wasRunning,
  }) async {
    try {
      await _repository.saveTimerState(
        selectedMinutes: _selectedMinutes,
        remainingSeconds: _remainingSeconds,
        wasRunning: wasRunning,
        sessionStartedAt: _sessionStartedAt,
        timerEndsAt: _timerEndsAt,
      );
    } catch (error) {
      debugPrint('Error saving timer state: $error');
    }
  }

  Future<void> _clearTimerState() async {
    try {
      await _repository.clearTimerState();
    } catch (error) {
      debugPrint('Error clearing timer state: $error');
    }
  }

  // ==================== RESTORE TIMER ====================

  Future<void> restoreTimerState() async {
    if (_isRestoring || _disposed) return;

    _isRestoring = true;

    try {
      final state = await _repository.getTimerState();

      if (_disposed || state == null) return;

      final minutes = state['selectedMinutes'];
      final remaining = state['remainingSeconds'];

      if (minutes is! int ||
          remaining is! int ||
          ![30, 45, 60].contains(minutes) ||
          remaining < 0 ||
          remaining > minutes * 60) {
        await _clearTimerState();
        return;
      }

      _selectedMinutes = minutes;
      _remainingSeconds = remaining;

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
        _isRunning = false;

        await _clearTimerState();

        _safeNotify();
        return;
      }

      // Timer đã chạy trước khi ứng dụng đóng.
      if (wasRunning && _timerEndsAt != null) {
        final difference = _timerEndsAt!
            .difference(DateTime.now())
            .inMilliseconds;

        if (difference <= 0) {
          _remainingSeconds = 0;
          _isRunning = false;
          _timerEndsAt = null;

          await _saveCompletedSession();
          return;
        }

        _remainingSeconds = (difference + 999) ~/ 1000;
      }

      // Khôi phục ở trạng thái tạm dừng.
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

      if (_disposed) return;

      await loadHabits();
    } catch (error) {
      debugPrint('Error saving habit: $error');
    }
  }

  // ==================== STUDY HISTORY ====================

  Future<void> loadSessionHistory() async {
    if (_disposed || _isLoadingHistory) return;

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

  List<StudySessionModel> getSessionsByHabit(String habitId) {
    return List.unmodifiable(
      _sessions.where(
        (session) => session.habitId == habitId,
      ),
    );
  }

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

  Future<void> deleteStudySession(String sessionId) async {
    try {
      await _repository.deleteSession(sessionId);

      if (_disposed) return;

      await loadSessionHistory();
      await loadStatistics();
    } catch (error) {
      debugPrint('Error deleting study session: $error');
    }
  }

  Future<void> clearStudyHistory() async {
    try {
      await _repository.clearSessionHistory();

      if (_disposed) return;

      _sessions = [];

      await loadStatistics();

      _safeNotify();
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

      final localToday = DateTime(
        now.year,
        now.month,
        now.day,
      );

      final startOfWeek = localToday.subtract(
        Duration(days: now.weekday - 1),
      );

      final completedSessions = sessions.where((session) {
        return session.isCompleted &&
            !session.startedAt.isAfter(now);
      }).toList();

      // Tổng thời gian hôm nay.
      _studiedMinutesToday = completedSessions
          .where((session) {
            final date = session.startedAt;

            return date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
          })
          .fold<int>(
            0,
            (sum, session) => sum + session.durationMinutes,
          );

      // Tổng thời gian từ đầu tuần đến hiện tại.
      _studiedMinutesThisWeek = completedSessions
          .where((session) {
            final date = session.startedAt;

            return !date.isBefore(startOfWeek);
          })
          .fold<int>(
            0,
            (sum, session) => sum + session.durationMinutes,
          );

      // Dữ liệu biểu đồ 7 ngày gần nhất.
      final Map<DateTime, int> weeklyData = {};

      for (int i = 6; i >= 0; i--) {
        final date = localToday.subtract(
          Duration(days: i),
        );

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

      // Tính các ngày đã học.
      final Set<DateTime> studyDays = completedSessions.map((session) {
        final date = session.startedAt;

        return DateTime.utc(
          date.year,
          date.month,
          date.day,
        );
      }).toSet();

      // Current streak.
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

      // Best streak.
      _bestStreak = 0;

      if (studyDays.isNotEmpty) {
        final sortedDays = studyDays.toList()..sort();

        int currentBest = 1;
        int longestStreak = 1;

        for (int i = 1; i < sortedDays.length; i++) {
          final difference = sortedDays[i]
              .difference(sortedDays[i - 1])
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
    if (!_isRunning || _timerEndsAt == null || _disposed) {
      return;
    }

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

    _clearTimerState();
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
        habitId: '',
        habitName: '',
        startedAt: startedAt,
        durationMinutes: duration,
        isCompleted: true,
      );

      // Lưu phiên học.
      await _repository.saveSession(session);

      if (_disposed) return;

      _sessionStartedAt = null;

      // Xóa trạng thái Timer sau khi lưu thành công.
      await _repository.clearTimerState();

      if (_disposed) return;

      // Cập nhật lịch sử và thống kê.
      await loadSessionHistory();
      await loadStatistics();

      debugPrint('Study session saved successfully.');
    } catch (error) {
      debugPrint('Error saving study session: $error');

      // Giữ trạng thái phiên học để có thể khôi phục
      // và thử lưu lại khi mở ứng dụng.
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
