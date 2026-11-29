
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
  bool _isSavingSession = false;
  bool _disposed = false;

  int _studiedMinutesToday = 0;
  int _studiedMinutesThisWeek = 0;

  int _currentStreak = 0;
  int _bestStreak = 0;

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
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ==============================
  // STATISTICS
  // ==============================

  Future<void> loadStatistics() async {
    try {
      final sessions = await _repository.getSessions();

      final completedSessions = sessions
          .where((session) => session.isCompleted)
          .toList();

      final now = DateTime.now();

      final today = DateTime(
        now.year,
        now.month,
        now.day,
      );

      final startOfWeek = today.subtract(
        Duration(days: today.weekday - 1),
      );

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

      _studiedMinutesThisWeek = completedSessions
          .where((session) {
            final date = session.startedAt;

            return !date.isBefore(startOfWeek) &&
                !date.isAfter(now);
          })
          .fold(
            0,
            (sum, session) => sum + session.durationMinutes,
          );

      final studyDays = completedSessions.map((session) {
        final date = session.startedAt;

        return DateTime(
          date.year,
          date.month,
          date.day,
        );
      }).toSet();

      // Current streak
      _currentStreak = 0;

      var checkDate = today;

      if (!studyDays.contains(checkDate)) {
        checkDate = today.subtract(
          const Duration(days: 1),
        );
      }

      while (studyDays.contains(checkDate)) {
        _currentStreak++;

        checkDate = checkDate.subtract(
          const Duration(days: 1),
        );
      }

      // Best streak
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

      _safeNotify();
    } catch (error) {
      debugPrint('Error loading statistics: $error');
    }
  }

  // ==============================
  // SELECT TIMER DURATION
  // ==============================

  void selectDuration(int minutes) {
    if (_isRunning ||
        _isSavingSession ||
        ![30, 45, 60].contains(minutes)) {
      return;
    }

    _timer?.cancel();
    _timer = null;

    _selectedMinutes = minutes;
    _remainingSeconds = minutes * 60;

    _sessionStartedAt = null;
    _timerEndsAt = null;

    _safeNotify();
  }

  // ==============================
  // START TIMER
  // ==============================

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

    _startTicker();
  }

  // ==============================
  // TIMER TICKER
  // ==============================

  void _startTicker() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        _updateRemainingTime();
      },
    );
  }

  void _updateRemainingTime() {
    if (!_isRunning || _timerEndsAt == null) {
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

  // ==============================
  // PAUSE TIMER
  // ==============================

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
  }

  // ==============================
  // RESUME TIMER
  // ==============================

  void resumeTimer() {
    if (_isRunning ||
        _remainingSeconds <= 0 ||
        _isSavingSession) {
      return;
    }

    startTimer();
  }

  // ==============================
  // RESET TIMER
  // ==============================

  void resetTimer() {
    _timer?.cancel();
    _timer = null;

    _isRunning = false;

    _remainingSeconds = _selectedMinutes * 60;

    _sessionStartedAt = null;
    _timerEndsAt = null;

    _safeNotify();
  }

  // ==============================
  // COMPLETE TIMER
  // ==============================

  void _completeTimer() {
    if (!_isRunning || _isSavingSession) {
      return;
    }

    _timer?.cancel();
    _timer = null;

    _isRunning = false;
    _remainingSeconds = 0;
    _timerEndsAt = null;

    _safeNotify();

    _saveCompletedSession();
  }

  // ==============================
  // SAVE STUDY SESSION
  // ==============================

  Future<void> _saveCompletedSession() async {
    if (_isSavingSession) return;

    final startedAt = _sessionStartedAt;

    if (startedAt == null) return;

    final duration = _selectedMinutes;

    _isSavingSession = true;

    _sessionStartedAt = null;

    _safeNotify();

    try {
      final session = StudySessionModel(
        id: DateTime.now()
            .microsecondsSinceEpoch
            .toString(),
        startedAt: startedAt,
        durationMinutes: duration,
        isCompleted: true,
      );

      await _repository.saveSession(session);

      await loadStatistics();

      debugPrint('Study session saved successfully.');
    } catch (error) {
      debugPrint('Error saving study session: $error');
    } finally {
      _isSavingSession = false;
      _safeNotify();
    }
  }

  // ==============================
  // DISPOSE
  // ==============================

  @override
  void dispose() {
    _disposed = true;

    _timer?.cancel();
    _timer = null;

    super.dispose();
  }
}
