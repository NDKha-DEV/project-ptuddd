import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/habit_model.dart';
import '../models/study_session_model.dart';

class HabitRepository {
  HabitRepository({this.supabaseReady = false, SupabaseClient? client})
    : _injectedClient = client;

  static const String defaultLocalUid = 'local';
  static const String _table = 'study_sessions';

  static const String _habitsKey = 'm5_habits';
  static const String _dailyGoalKey = 'm5_daily_study_goal';

  final bool supabaseReady;
  final SupabaseClient? _injectedClient;

  SupabaseClient? get _supabase {
    if (_injectedClient != null) return _injectedClient;
    if (!supabaseReady) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String _normalizeUid(String uid) {
    final trimmed = uid.trim();
    return trimmed.isEmpty ? defaultLocalUid : trimmed;
  }

  bool canSyncRemote(String uid) {
    final normalized = _normalizeUid(uid);
    return normalized != defaultLocalUid && _supabase != null;
  }

  String _sessionsKey(String uid) => 'm5_study_sessions_${_normalizeUid(uid)}';
  String _pendingKey(String uid) => 'm5_pending_sessions_${_normalizeUid(uid)}';
  String _timerStateKey(String uid) =>
      'm5_study_timer_state_${_normalizeUid(uid)}';

  Future<void> _writeQueue = Future<void>.value();

  Future<T> _withWriteLock<T>(Future<T> Function() action) {
    final result = _writeQueue.then((_) => action());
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
      final habits = <HabitModel>[];
      for (final item in decoded) {
        if (item is Map) {
          try {
            habits.add(HabitModel.fromMap(Map<String, dynamic>.from(item)));
          } catch (_) {}
        }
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
      final index = habits.indexWhere((item) => item.id == habit.id);
      if (index != -1) {
        habits[index] = habit;
      } else {
        habits.add(habit);
      }
      await prefs.setString(
        _habitsKey,
        jsonEncode(habits.map((item) => item.toMap()).toList()),
      );
    });
  }

  Future<void> deleteHabit(String habitId) {
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final habits = await getHabits();
      habits.removeWhere((habit) => habit.id == habitId);
      await prefs.setString(
        _habitsKey,
        jsonEncode(habits.map((item) => item.toMap()).toList()),
      );
    });
  }

  // ==================== STUDY SESSIONS ====================

  List<StudySessionModel> _decodeSessionList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final list = <StudySessionModel>[];
      for (final item in decoded) {
        if (item is Map) {
          try {
            list.add(
              StudySessionModel.fromMap(Map<String, dynamic>.from(item)),
            );
          } catch (_) {}
        }
      }
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> flushPendingSessions(String uid) async {
    final normalized = _normalizeUid(uid);
    if (!canSyncRemote(normalized)) return;

    final prefs = await SharedPreferences.getInstance();
    final pending = _decodeSessionList(
      prefs.getString(_pendingKey(normalized)),
    );
    if (pending.isEmpty) return;

    final remaining = <StudySessionModel>[];
    for (final session in pending) {
      try {
        await _supabase!.from(_table).insert(session.toSupabaseRow(normalized));
      } on PostgrestException catch (e) {
        // 23505 = đã tồn tại trên server -> coi như đã đồng bộ xong.
        if (e.code != '23505') {
          remaining.add(session);
        }
      } catch (_) {
        remaining.add(session);
      }
    }

    if (remaining.isEmpty) {
      await prefs.remove(_pendingKey(normalized));
    } else {
      await prefs.setString(
        _pendingKey(normalized),
        jsonEncode(remaining.map((s) => s.toMap()).toList()),
      );
    }
  }

  Future<List<StudySessionModel>> getSessions({
    String uid = defaultLocalUid,
  }) async {
    final normalized = _normalizeUid(uid);
    final prefs = await SharedPreferences.getInstance();

    if (canSyncRemote(normalized)) {
      try {
        await flushPendingSessions(normalized);
        final rows = await _supabase!
            .from(_table)
            .select('id, started_at, completed_at, planned_minutes, segments')
            .eq('user_id', normalized)
            .order('started_at', ascending: false);

        final remoteSessions = [
          for (final row in rows)
            StudySessionModel.fromSupabaseRow(Map<String, dynamic>.from(row)),
        ];

        final pending = _decodeSessionList(
          prefs.getString(_pendingKey(normalized)),
        );
        final mergedMap = <String, StudySessionModel>{
          for (final s in remoteSessions) s.id: s,
          for (final s in pending) s.id: s,
        };
        final merged = mergedMap.values.toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

        await prefs.setString(
          _sessionsKey(normalized),
          jsonEncode(merged.map((s) => s.toMap()).toList()),
        );
        return merged;
      } catch (_) {
        // Mất mạng -> đọc tạm cache trên máy.
      }
    }

    final local = _decodeSessionList(prefs.getString(_sessionsKey(normalized)));
    final pending = _decodeSessionList(
      prefs.getString(_pendingKey(normalized)),
    );
    final mergedMap = <String, StudySessionModel>{
      for (final s in local) s.id: s,
      for (final s in pending) s.id: s,
    };
    return mergedMap.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  Future<void> saveSession(
    StudySessionModel session, {
    String uid = defaultLocalUid,
  }) {
    final normalized = _normalizeUid(uid);
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();

      // 1. Luôn lưu ngay vào cache local trên máy.
      final local =
          _decodeSessionList(prefs.getString(_sessionsKey(normalized)))
            ..removeWhere((item) => item.id == session.id)
            ..insert(0, session);
      await prefs.setString(
        _sessionsKey(normalized),
        jsonEncode(local.map((s) => s.toMap()).toList()),
      );

      if (!canSyncRemote(normalized)) return;

      // 2. Thử gửi lên Supabase; nếu mất mạng thì đưa vào hàng đợi gửi bù.
      try {
        await _supabase!.from(_table).insert(session.toSupabaseRow(normalized));
      } on PostgrestException catch (e) {
        if (e.code != '23505') {
          await _enqueuePending(prefs, normalized, session);
        }
      } catch (_) {
        await _enqueuePending(prefs, normalized, session);
      }
    });
  }

  Future<void> _enqueuePending(
    SharedPreferences prefs,
    String uid,
    StudySessionModel session,
  ) async {
    final pending = _decodeSessionList(prefs.getString(_pendingKey(uid)))
      ..removeWhere((item) => item.id == session.id)
      ..insert(0, session);
    await prefs.setString(
      _pendingKey(uid),
      jsonEncode(pending.map((s) => s.toMap()).toList()),
    );
  }

  Future<List<StudySessionModel>> getSessionHistory({
    String uid = defaultLocalUid,
  }) async {
    final sessions = await getSessions(uid: uid);
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return sessions;
  }

  Future<void> deleteSession(String sessionId, {String uid = defaultLocalUid}) {
    final normalized = _normalizeUid(uid);
    return _withWriteLock(() async {
      if (canSyncRemote(normalized)) {
        await _supabase!
            .from(_table)
            .delete()
            .eq('user_id', normalized)
            .eq('id', sessionId);
      }

      final prefs = await SharedPreferences.getInstance();
      final sessions = _decodeSessionList(
        prefs.getString(_sessionsKey(normalized)),
      )..removeWhere((s) => s.id == sessionId);
      await prefs.setString(
        _sessionsKey(normalized),
        jsonEncode(sessions.map((s) => s.toMap()).toList()),
      );

      final pending = _decodeSessionList(
        prefs.getString(_pendingKey(normalized)),
      )..removeWhere((s) => s.id == sessionId);
      if (pending.isEmpty) {
        await prefs.remove(_pendingKey(normalized));
      } else {
        await prefs.setString(
          _pendingKey(normalized),
          jsonEncode(pending.map((s) => s.toMap()).toList()),
        );
      }
    });
  }

  Future<void> clearSessionHistory({String uid = defaultLocalUid}) {
    final normalized = _normalizeUid(uid);
    return _withWriteLock(() async {
      if (canSyncRemote(normalized)) {
        await _supabase!.from(_table).delete().eq('user_id', normalized);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionsKey(normalized));
      await prefs.remove(_pendingKey(normalized));
    });
  }

  // ==================== DAILY STUDY GOAL (FALLBACK LOCAL) ====================

  Future<int> getDailyStudyGoal() async {
    final prefs = await SharedPreferences.getInstance();
    final goal = prefs.getInt(_dailyGoalKey);
    if (goal == null || goal < 1 || goal > 1440) return 30;
    return goal;
  }

  Future<void> saveDailyStudyGoal(int minutes) {
    if (minutes < 1 || minutes > 1440) {
      throw ArgumentError('Mục tiêu học phải từ 1 đến 1440 phút.');
    }
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_dailyGoalKey, minutes);
    });
  }

  // ==================== TIMER STATE ====================

  Future<void> saveTimerState({
    String uid = defaultLocalUid,
    required int selectedMinutes,
    required int remainingSeconds,
    required bool wasRunning,
    DateTime? sessionStartedAt,
    DateTime? timerEndsAt,
    DateTime? activeSegmentStart,
    List<StudySegment> segments = const [],
  }) {
    if (![30, 45, 60].contains(selectedMinutes) ||
        remainingSeconds < 0 ||
        remainingSeconds > selectedMinutes * 60) {
      throw ArgumentError('Timer state không hợp lệ');
    }

    final normalized = _normalizeUid(uid);
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      final state = {
        'selectedMinutes': selectedMinutes,
        'remainingSeconds': remainingSeconds,
        'wasRunning': wasRunning,
        'sessionStartedAt': sessionStartedAt?.toIso8601String(),
        'timerEndsAt': timerEndsAt?.toIso8601String(),
        'activeSegmentStart': activeSegmentStart?.toIso8601String(),
        'segments': segments.map((s) => s.toJson()).toList(),
      };
      await prefs.setString(_timerStateKey(normalized), jsonEncode(state));
    });
  }

  Future getTimerState({String uid = defaultLocalUid}) async {
    final normalized = _normalizeUid(uid);
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_timerStateKey(normalized));
    if (data == null || data.isEmpty) return null;

    try {
      final decoded = jsonDecode(data);
      if (decoded is! Map) {
        await clearTimerState(uid: normalized);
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
        await clearTimerState(uid: normalized);
        return null;
      }

      for (final key in [
        'sessionStartedAt',
        'timerEndsAt',
        'activeSegmentStart',
      ]) {
        final value = state[key];
        if (value != null &&
            (value is! String || DateTime.tryParse(value) == null)) {
          await clearTimerState(uid: normalized);
          return null;
        }
      }

      return state;
    } catch (_) {
      await clearTimerState(uid: normalized);
      return null;
    }
  }

  Future<void> clearTimerState({String uid = defaultLocalUid}) {
    final normalized = _normalizeUid(uid);
    return _withWriteLock(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_timerStateKey(normalized));
    });
  }
}
