
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit_model.dart';
import '../models/study_session_model.dart';

class HabitRepository {
  static const String _habitsKey = 'm5_habits';
  static const String _sessionsKey = 'm5_study_sessions';
  static const String _timerStateKey = 'm5_study_timer_state';
  static const String _dailyGoalKey = 'm5_daily_study_goal';

  // Hàng đợi ghi dữ liệu.
  Future<void> _writeQueue = Future<void>.value();

  Future<T> _withWriteLock<T>(
    Future<T> Function() action,
  ) {
    final result = _writeQueue.then((_) => action());

    // Luôn phục hồi hàng đợi kể cả khi một thao tác thất bại.
    _writeQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  // ==================== HABITS ====================

  Future<List<HabitModel>> getHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_habitsKey);

    if (data == null || data.isEmpty) return [];

    try {
      final decoded = jsonDecode(data);

      if (decoded is! List) return [];

      final List<HabitModel> habits = [];

      for (final item in decoded) {
        try {
          if (item is Map) {
            habits.add(
              HabitModel.fromMap(
                Map<String, dynamic>.from(item),
              ),
            );
          }
        } catch (_) {
          continue;
        }
      }

      return habits;
    } catch (error) {
      return [];
    }
  }

  Future<void> saveHabit(HabitModel habit) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final habits = await getHabits();

      final index = habits.indexWhere(
        (item) => item.id == habit.id,
      );

      if (index != -1) {
        habits[index] = habit;
      } else {
        habits.add(habit);
      }

      await prefs.setString(
        _habitsKey,
        jsonEncode(
          habits.map((item) => item.toMap()).toList(),
        ),
      );
    });
  }

  Future<void> deleteHabit(String habitId) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final habits = await getHabits();

      habits.removeWhere(
        (habit) => habit.id == habitId,
      );

      await prefs.setString(
        _habitsKey,
        jsonEncode(
          habits.map((item) => item.toMap()).toList(),
        ),
      );
    });
  }

  // ==================== STUDY SESSIONS ====================

  Future<List<StudySessionModel>> getSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_sessionsKey);

    if (data == null || data.isEmpty) return [];

    try {
      final decoded = jsonDecode(data);

      if (decoded is! List) return [];

      final List<StudySessionModel> sessions = [];

      for (final item in decoded) {
        try {
          if (item is Map) {
            sessions.add(
              StudySessionModel.fromMap(
                Map<String, dynamic>.from(item),
              ),
            );
          }
        } catch (_) {
          continue;
        }
      }

      return sessions;
    } catch (error) {
      return [];
    }
  }

  Future<void> saveSession(StudySessionModel session) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final sessions = await getSessions();

      // ID được sử dụng để chống lưu trùng phiên học.
      final index = sessions.indexWhere(
        (item) => item.id == session.id,
      );

      if (index != -1) {
        sessions[index] = session;
      } else {
        sessions.add(session);
      }

      await prefs.setString(
        _sessionsKey,
        jsonEncode(
          sessions.map((item) => item.toMap()).toList(),
        ),
      );
    });
  }

  Future<void> updateSession(StudySessionModel session) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final sessions = await getSessions();

      final index = sessions.indexWhere(
        (item) => item.id == session.id,
      );

      if (index == -1) return;

      sessions[index] = session;

      await prefs.setString(
        _sessionsKey,
        jsonEncode(
          sessions.map((item) => item.toMap()).toList(),
        ),
      );
    });
  }

  Future<List<StudySessionModel>> getSessionHistory() async {
    final sessions = await getSessions();

    sessions.sort(
      (a, b) => b.startedAt.compareTo(a.startedAt),
    );

    return sessions;
  }

  Future<List<StudySessionModel>> getCompletedSessions() async {
    final sessions = await getSessionHistory();

    return sessions
        .where((session) => session.isCompleted)
        .toList();
  }

  Future<List<StudySessionModel>> getSessionsByHabit(
    String habitId,
  ) async {
    final sessions = await getSessionHistory();

    return sessions
        .where((session) => session.habitId == habitId)
        .toList();
  }

  Future<int> getTotalStudyMinutes() async {
    final sessions = await getCompletedSessions();

    return sessions.fold<int>(
      0,
      (total, session) => total + session.durationMinutes,
    );
  }

  Future<int> getCompletedSessionCount() async {
    final sessions = await getCompletedSessions();

    return sessions.length;
  }

  Future<void> deleteSession(String sessionId) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final sessions = await getSessions();

      sessions.removeWhere(
        (session) => session.id == sessionId,
      );

      await prefs.setString(
        _sessionsKey,
        jsonEncode(
          sessions.map((item) => item.toMap()).toList(),
        ),
      );
    });
  }

  Future<void> clearSessionHistory() {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_sessionsKey);
    });
  }

  // ==================== DAILY STUDY GOAL ====================

  Future<int> getDailyStudyGoal() async {
    final prefs = await SharedPreferences.getInstance();

    final goal = prefs.getInt(_dailyGoalKey);

    if (goal == null || goal < 1 || goal > 1440) {
      return 30;
    }

    return goal;
  }

  Future<void> saveDailyStudyGoal(int minutes) {
    if (minutes < 1 || minutes > 1440) {
      throw ArgumentError(
        'Mục tiêu học phải từ 1 đến 1440 phút.',
      );
    }

    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setInt(_dailyGoalKey, minutes);
    });
  }

  // ==================== TIMER STATE ====================

  Future<void> saveTimerState({
    required int selectedMinutes,
    required int remainingSeconds,
    required bool wasRunning,
    DateTime? sessionStartedAt,
    DateTime? timerEndsAt,
  }) {
    if (![30, 45, 60].contains(selectedMinutes) ||
        remainingSeconds < 0 ||
        remainingSeconds > selectedMinutes * 60) {
      throw ArgumentError('Timer state không hợp lệ');
    }

    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();

      final state = {
        'selectedMinutes': selectedMinutes,
        'remainingSeconds': remainingSeconds,
        'wasRunning': wasRunning,
        'sessionStartedAt': sessionStartedAt?.toIso8601String(),
        'timerEndsAt': timerEndsAt?.toIso8601String(),
      };

      await prefs.setString(
        _timerStateKey,
        jsonEncode(state),
      );
    });
  }

  Future<Map<String, dynamic>?> getTimerState() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_timerStateKey);

    if (data == null || data.isEmpty) return null;

    try {
      final decoded = jsonDecode(data);

      if (decoded is! Map) {
        await clearTimerState();
        return null;
      }

      final state = Map<String, dynamic>.from(decoded);

      final selectedMinutes = state['selectedMinutes'];
      final remainingSeconds = state['remainingSeconds'];
      final wasRunning = state['wasRunning'];

      if (selectedMinutes is! int ||
          ![30, 45, 60].contains(selectedMinutes) ||
          remainingSeconds is! int ||
          remainingSeconds < 0 ||
          remainingSeconds > selectedMinutes * 60 ||
          wasRunning is! bool) {
        await clearTimerState();
        return null;
      }

      for (final key in [
        'sessionStartedAt',
        'timerEndsAt',
      ]) {
        final value = state[key];

        if (value != null &&
            (value is! String ||
                DateTime.tryParse(value) == null)) {
          await clearTimerState();
          return null;
        }
      }

      return state;
    } catch (error) {
      await clearTimerState();
      return null;
    }
  }

  Future<void> clearTimerState() {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_timerStateKey);
    });
  }
}
