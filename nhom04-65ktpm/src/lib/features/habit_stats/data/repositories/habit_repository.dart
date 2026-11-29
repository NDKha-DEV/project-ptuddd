
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit_model.dart';
import '../models/study_session_model.dart';

class HabitRepository {
  static const String _habitsKey = 'm5_habits';
  static const String _sessionsKey = 'm5_study_sessions';
  static const String _timerStateKey = 'm5_study_timer_state';

  // HABITS

  Future<List<HabitModel>> getHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_habitsKey);

    if (data == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(data);

      return decoded
          .map((item) => HabitModel.fromMap(
                Map<String, dynamic>.from(item),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHabit(HabitModel habit) async {
    final habits = await getHabits();

    // Thêm mới hoặc cập nhật thói quen.
    habits.removeWhere((item) => item.id == habit.id);
    habits.add(habit);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _habitsKey,
      jsonEncode(habits.map((item) => item.toMap()).toList()),
    );
  }

  // DELETE HABIT

  Future<void> deleteHabit(String habitId) async {
    final habits = await getHabits();

    habits.removeWhere((habit) => habit.id == habitId);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _habitsKey,
      jsonEncode(habits.map((item) => item.toMap()).toList()),
    );
  }

  // STUDY SESSIONS

  Future<List<StudySessionModel>> getSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_sessionsKey);

    if (data == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(data);

      return decoded
          .map((item) => StudySessionModel.fromMap(
                Map<String, dynamic>.from(item),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSession(StudySessionModel session) async {
    final sessions = await getSessions();

    if (sessions.any((item) => item.id == session.id)) {
      return;
    }

    sessions.add(session);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _sessionsKey,
      jsonEncode(sessions.map((item) => item.toMap()).toList()),
    );
  }

  // TIMER STATE

  Future<void> saveTimerState({
    required int selectedMinutes,
    required int remainingSeconds,
    required bool wasRunning,
    DateTime? sessionStartedAt,
    DateTime? timerEndsAt,
  }) async {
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
  }

  Future<Map<String, dynamic>?> getTimerState() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_timerStateKey);

    if (data == null) return null;

    try {
      return Map<String, dynamic>.from(
        jsonDecode(data) as Map,
      );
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
