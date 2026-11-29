
import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit_model.dart';
import '../models/study_session_model.dart';

class HabitRepository {
  static const String _habitsKey = 'm5_habits';
  static const String _sessionsKey = 'm5_study_sessions';
  static const String _timerStateKey = 'm5_study_timer_state';

  Future<void> _writeQueue = Future<void>.value();

  Future<T> _withWriteLock<T>(
    Future<T> Function() action,
  ) {
    final completer = Completer<T>();

    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    return completer.future;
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
        } catch (_) {}
      }

      return habits;
    } catch (_) {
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
        } catch (_) {}
      }

      return sessions;
    } catch (_) {
      return [];
    }
  }

  // Lưu phiên học, không cho phép trùng ID.
  Future<void> saveSession(StudySessionModel session) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final sessions = await getSessions();

      if (sessions.any((item) => item.id == session.id)) {
        return;
      }

      sessions.add(session);

      await prefs.setString(
        _sessionsKey,
        jsonEncode(
          sessions.map((item) => item.toMap()).toList(),
        ),
      );
    });
  }

  // Cập nhật phiên học.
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

  // Lấy lịch sử phiên học mới nhất trước.
  Future<List<StudySessionModel>> getSessionHistory() async {
    final sessions = await getSessions();

    sessions.sort(
      (a, b) => b.startedAt.compareTo(a.startedAt),
    );

    return sessions;
  }

  // Chỉ lấy các phiên đã hoàn thành.
  Future<List<StudySessionModel>> getCompletedSessions() async {
    final sessions = await getSessionHistory();

    return sessions
        .where((session) => session.isCompleted)
        .toList();
  }

  // Lọc lịch sử theo thói quen.
  Future<List<StudySessionModel>> getSessionsByHabit(
    String habitId,
  ) async {
    final sessions = await getSessionHistory();

    return sessions
        .where((session) => session.habitId == habitId)
        .toList();
  }

  // Tính tổng thời gian học (phút).
  Future<int> getTotalStudyMinutes() async {
    final sessions = await getCompletedSessions();

    return sessions.fold<int>(
      0,
      (total, session) => total + session.durationMinutes,
    );
  }

  // Đếm số phiên học hoàn thành.
  Future<int> getCompletedSessionCount() async {
    final sessions = await getCompletedSessions();

    return sessions.length;
  }

  // Xóa một phiên học.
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

  // Xóa toàn bộ lịch sử phiên học.
  Future<void> clearSessionHistory() {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove(_sessionsKey);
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
    if (selectedMinutes <= 0 || remainingSeconds < 0) {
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
          selectedMinutes <= 0 ||
          remainingSeconds is! int ||
          remainingSeconds < 0 ||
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
    } catch (_) {
      await clearTimerState();
      return null;
    }
  }

  Future<void> clearTimerState() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_timerStateKey);
  }
}
