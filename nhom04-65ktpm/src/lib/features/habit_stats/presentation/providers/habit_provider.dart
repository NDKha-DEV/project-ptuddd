import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../assessment/data/models/exercise_attempt.dart';
import '../../data/models/habit_model.dart';
import '../../data/models/study_session_model.dart';
import '../../data/repositories/habit_repository.dart';

class HabitProvider extends ChangeNotifier {
  final HabitRepository _repository;

  HabitProvider(this._repository);

  Timer? _timer;

  String _uid = HabitRepository.defaultLocalUid;
  bool _hasLoadedForUid = false;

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
  Future<void> Function(int minutes)? _onSyncDailyGoalToProfile;

  Map<DateTime, int> _studiedMinutesByDay = {};

  List<HabitModel> _habits = [];
  List<StudySessionModel> _sessions = [];
  List<ExerciseAttempt> _externalAttempts = [];

  DateTime? _sessionStartedAt;
  DateTime? _timerEndsAt;
  DateTime? _activeSegmentStart;
  List<StudySegment> _segments = [];

  // ==================== GETTERS ====================

  String get uid => _uid;
  List<HabitModel> get habits => List.unmodifiable(_habits);
  List<StudySessionModel> get sessions => List.unmodifiable(_sessions);

  List<StudySessionModel> get completedSessions =>
      List.unmodifiable(_sessions.where((session) => session.isCompleted));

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
      .fold<int>(0, (total, session) => total + session.durationMinutes);

  int get totalCompletedSessions =>
      _sessions.where((session) => session.isCompleted).length;

  double get dailyGoalProgress {
    if (_dailyGoalMinutes <= 0) return 0;
    return (_studiedMinutesToday / _dailyGoalMinutes)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  int get remainingGoalMinutes {
    final remaining = _dailyGoalMinutes - _studiedMinutesToday;
    return remaining > 0 ? remaining : 0;
  }

  bool get isDailyGoalCompleted => _studiedMinutesToday >= _dailyGoalMinutes;

  String get formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  // ==================== SYNC EXTERNAL CONTEXT (AUTH / PROFILE / M3) ====================

  Future<void> syncUid(String? nextUid) async {
    final normalized = (nextUid == null || nextUid.trim().isEmpty)
        ? HabitRepository.defaultLocalUid
        : nextUid.trim();

    if (normalized == _uid && _hasLoadedForUid) {
      await _repository.flushPendingSessions(_uid);
      return;
    }

    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _timerEndsAt = null;
    _activeSegmentStart = null;
    _sessionStartedAt = null;
    _segments = [];
    _selectedMinutes = 30;
    _remainingSeconds = 1800;

    _uid = normalized;
    _hasLoadedForUid = true;
    await restoreTimerState();
    await loadSessionHistory();
    await loadStatistics();
  }

  void syncDailyGoalFromProfile(
    int? profileGoalMinutes, {
    Future<void> Function(int minutes)? onSaveToProfile,
  }) {
    _onSyncDailyGoalToProfile = onSaveToProfile;
    if (profileGoalMinutes != null &&
        profileGoalMinutes >= 1 &&
        profileGoalMinutes <= 1440 &&
        _dailyGoalMinutes != profileGoalMinutes) {
      _dailyGoalMinutes = profileGoalMinutes;
      _safeNotify();
    }
  }

  void updateExternalAttempts(List<ExerciseAttempt> attempts) {
    _externalAttempts = List.unmodifiable(attempts);
    _recomputeStatisticsFromCachedData();
    _safeNotify();
  }

  // ==================== DAILY STUDY GOAL ====================

  Future<void> loadDailyStudyGoal() async {
    if (_onSyncDailyGoalToProfile != null) return;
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
      if (_onSyncDailyGoalToProfile != null) {
        await _onSyncDailyGoalToProfile!(minutes);
      }
      if (_disposed) return;
      _dailyGoalMinutes = minutes;
      _safeNotify();
    } catch (error) {
      debugPrint('Error saving daily goal: $error');
    }
  }

  // ==================== TIMER PERSISTENCE ====================

  Future<void> _saveCurrentTimerState({required bool wasRunning}) async {
    try {
      await _repository.saveTimerState(
        uid: _uid,
        selectedMinutes: _selectedMinutes,
        remainingSeconds: _remainingSeconds,
        wasRunning: wasRunning,
        sessionStartedAt: _sessionStartedAt,
        timerEndsAt: _timerEndsAt,
        activeSegmentStart: _activeSegmentStart,
        segments: _segments,
      );
    } catch (error) {
      debugPrint('Error saving timer state: $error');
    }
  }

  Future<void> _clearTimerState() async {
    try {
      await _repository.clearTimerState(uid: _uid);
    } catch (error) {
      debugPrint('Error clearing timer state: $error');
    }
  }

  // ==================== RESTORE TIMER ====================

  Future<void> restoreTimerState() async {
    if (_isRestoring || _disposed) return;
    _isRestoring = true;

    try {
      final state = await _repository.getTimerState(uid: _uid);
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
      final activeSegString = state['activeSegmentStart'];

      _sessionStartedAt = startedAtString is String
          ? DateTime.tryParse(startedAtString)
          : null;
      _timerEndsAt = endsAtString is String
          ? DateTime.tryParse(endsAtString)
          : null;
      _activeSegmentStart = activeSegString is String
          ? DateTime.tryParse(activeSegString)
          : null;

      final rawSegments = state['segments'];
      _segments = rawSegments is List
          ? [
              for (final item in rawSegments)
                if (item is Map)
                  StudySegment.fromJson(Map<String, dynamic>.from(item)),
            ]
          : [];

      final wasRunning = state['wasRunning'] == true;

      if (_sessionStartedAt == null) {
        _remainingSeconds = _selectedMinutes * 60;
        _timerEndsAt = null;
        _activeSegmentStart = null;
        _segments = [];
        _isRunning = false;
        await _clearTimerState();
        _safeNotify();
        return;
      }

      if (wasRunning && _timerEndsAt != null) {
        final now = DateTime.now();
        final difference = _timerEndsAt!.difference(now).inMilliseconds;

        if (difference <= 0) {
          final segStart = _activeSegmentStart ?? _sessionStartedAt!;
          _segments.add(StudySegment(start: segStart, end: _timerEndsAt!));
          _activeSegmentStart = null;
          _remainingSeconds = 0;
          _isRunning = false;
          final completedAt = _timerEndsAt!;
          _timerEndsAt = null;

          await _saveCompletedSession(completedAtOverride: completedAt);
          return;
        }

        if (_activeSegmentStart != null) {
          _segments.add(StudySegment(start: _activeSegmentStart!, end: now));
          _activeSegmentStart = null;
        }
        _remainingSeconds = (difference + 999) ~/ 1000;
      }

      _isRunning = false;
      _timerEndsAt = null;
      _activeSegmentStart = null;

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
      final sessions = await _repository.getSessionHistory(uid: _uid);
      if (_disposed) return;
      _sessions = sessions;
      _recomputeStatisticsFromCachedData();
    } catch (error) {
      debugPrint('Error loading session history: $error');
    } finally {
      _isLoadingHistory = false;
      _safeNotify();
    }
  }

  List<StudySessionModel> getSessionsByHabit(String habitId) {
    return List.unmodifiable(
      _sessions.where((session) => session.habitId == habitId),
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
    if (query.isEmpty) return List.unmodifiable(_sessions);
    return List.unmodifiable(
      _sessions.where(
        (session) => session.habitName.toLowerCase().contains(query),
      ),
    );
  }

  Future<void> deleteStudySession(String sessionId) async {
    try {
      await _repository.deleteSession(sessionId, uid: _uid);
      if (_disposed) return;
      await loadSessionHistory();
      await loadStatistics();
    } catch (error) {
      debugPrint('Error deleting study session: $error');
    }
  }

  Future<void> clearStudyHistory() async {
    try {
      await _repository.clearSessionHistory(uid: _uid);
      if (_disposed) return;
      _sessions = [];
      _recomputeStatisticsFromCachedData();
      _safeNotify();
    } catch (error) {
      debugPrint('Error clearing study history: $error');
    }
  }

  // ==================== MERGED STATISTICS (M3 + M5) ====================

  Future<void> loadStatistics() async {
    try {
      final sessions = await _repository.getSessions(uid: _uid);
      if (_disposed) return;
      _sessions = sessions;
      _recomputeStatisticsFromCachedData();
      _safeNotify();
    } catch (error) {
      debugPrint('Error loading statistics: $error');
    }
  }

  void _recomputeStatisticsFromCachedData() {
    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final localToday = DateTime(now.year, now.month, now.day);
    final startOfWeek = localToday.subtract(Duration(days: now.weekday - 1));

    // 1. Gom tất cả khoảng thời gian học từ M5 (study_sessions) và M3 (exercise_attempts).
    final rawIntervals = <StudySegment>[];

    for (final session in _sessions) {
      if (!session.isCompleted || session.startedAt.isAfter(now)) continue;
      if (session.segments.isNotEmpty) {
        rawIntervals.addAll(session.segments);
      } else {
        rawIntervals.add(
          StudySegment(start: session.startedAt, end: session.completedAt),
        );
      }
    }

    for (final attempt in _externalAttempts) {
      final start = attempt.startedAt.toLocal();
      final end = attempt.completedAt.toLocal();
      if (start.isAfter(now)) continue;
      rawIntervals.add(
        StudySegment(start: start, end: end.isBefore(start) ? start : end),
      );
    }

    // 2. Gộp các khoảng chồng lấn để phần thời gian trùng chỉ tính một lần.
    final mergedIntervals = _mergeIntervals(rawIntervals);

    // 3. Chia theo từng ngày (giờ trên máy) và quy đổi sang phút.
    final secondsByDay = <DateTime, int>{};
    for (final interval in mergedIntervals) {
      var cursor = interval.start;
      final end = interval.end;
      if (!end.isAfter(cursor)) continue;

      while (cursor.isBefore(end)) {
        final dayKey = DateTime(cursor.year, cursor.month, cursor.day);
        final nextMidnight = dayKey.add(const Duration(days: 1));
        final sliceEnd = end.isBefore(nextMidnight) ? end : nextMidnight;
        final secs = sliceEnd.difference(cursor).inSeconds;
        if (secs > 0) {
          secondsByDay[dayKey] = (secondsByDay[dayKey] ?? 0) + secs;
        }
        cursor = sliceEnd;
      }
    }

    final minutesByDay = <DateTime, int>{
      for (final entry in secondsByDay.entries)
        entry.key: (entry.value / 60).ceil(),
    };

    _studiedMinutesToday = minutesByDay[localToday] ?? 0;

    _studiedMinutesThisWeek = minutesByDay.entries
        .where(
          (e) => !e.key.isBefore(startOfWeek) && !e.key.isAfter(localToday),
        )
        .fold<int>(0, (sum, e) => sum + e.value);

    final weeklyData = <DateTime, int>{};
    for (int i = 6; i >= 0; i--) {
      final date = localToday.subtract(Duration(days: i));
      weeklyData[date] = minutesByDay[date] ?? 0;
    }
    _studiedMinutesByDay = weeklyData;

    // 4. Tính Streak từ tập hợp các ngày có thời gian học > 0.
    final studyDays = minutesByDay.entries
        .where((e) => e.value > 0)
        .map((e) => DateTime.utc(e.key.year, e.key.month, e.key.day))
        .toSet();

    _currentStreak = 0;
    final hasStudiedToday = studyDays.contains(todayUtc);
    var checkDate = hasStudiedToday
        ? todayUtc
        : todayUtc.subtract(const Duration(days: 1));

    while (studyDays.contains(checkDate)) {
      _currentStreak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    _bestStreak = 0;
    if (studyDays.isNotEmpty) {
      final sortedDays = studyDays.toList()..sort();
      int currentBest = 1;
      int longestStreak = 1;
      for (int i = 1; i < sortedDays.length; i++) {
        final diff = sortedDays[i].difference(sortedDays[i - 1]).inDays;
        if (diff == 1) {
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
  }

  List<StudySegment> _mergeIntervals(List<StudySegment> intervals) {
    final valid = intervals.where((i) => i.end.isAfter(i.start)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (valid.isEmpty) return const [];

    final merged = <StudySegment>[valid.first];
    for (var i = 1; i < valid.length; i++) {
      final current = valid[i];
      final last = merged.last;
      if (!current.start.isAfter(last.end)) {
        final newEnd = current.end.isAfter(last.end) ? current.end : last.end;
        merged[merged.length - 1] = StudySegment(
          start: last.start,
          end: newEnd,
        );
      } else {
        merged.add(current);
      }
    }
    return merged;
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
    _activeSegmentStart = null;
    _segments = [];

    _safeNotify();
    _saveCurrentTimerState(wasRunning: false);
  }

  // ==================== START TIMER ====================

  void startTimer() {
    if (_isRunning || _isSavingSession || _remainingSeconds <= 0) return;

    final now = DateTime.now();
    _sessionStartedAt ??= now;
    _activeSegmentStart = now;

    _isRunning = true;
    _timerEndsAt = now.add(Duration(seconds: _remainingSeconds));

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
    if (!_isRunning || _timerEndsAt == null || _disposed) return;

    final difference = _timerEndsAt!.difference(DateTime.now()).inMilliseconds;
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

    final now = DateTime.now();
    if (_timerEndsAt != null) {
      final difference = _timerEndsAt!.difference(now).inMilliseconds;
      _remainingSeconds = difference <= 0 ? 0 : (difference + 999) ~/ 1000;
    }

    if (_activeSegmentStart != null) {
      final end = now.isBefore(_activeSegmentStart!)
          ? _activeSegmentStart!
          : now;
      _segments.add(StudySegment(start: _activeSegmentStart!, end: end));
      _activeSegmentStart = null;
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
    if (_isRunning || _remainingSeconds <= 0 || _isSavingSession) return;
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
    _activeSegmentStart = null;
    _segments = [];

    _safeNotify();
    _clearTimerState();
  }

  // ==================== COMPLETE TIMER ====================

  void _completeTimer() {
    if (_isSavingSession) return;

    final completedAt = _timerEndsAt ?? DateTime.now();
    if (_activeSegmentStart != null) {
      final end = completedAt.isBefore(_activeSegmentStart!)
          ? _activeSegmentStart!
          : completedAt;
      _segments.add(StudySegment(start: _activeSegmentStart!, end: end));
      _activeSegmentStart = null;
    }

    _timer?.cancel();
    _timer = null;

    _isRunning = false;
    _remainingSeconds = 0;
    _timerEndsAt = null;

    _safeNotify();
    _saveCompletedSession(completedAtOverride: completedAt);
  }

  // ==================== SAVE COMPLETED SESSION ====================

  Future<void> _saveCompletedSession({DateTime? completedAtOverride}) async {
    if (_isSavingSession) return;

    final startedAt = _sessionStartedAt;
    if (startedAt == null) return;

    final duration = _selectedMinutes;
    final completedAt = completedAtOverride ?? DateTime.now();
    final sessionSegments = List<StudySegment>.from(_segments);

    _isSavingSession = true;
    _safeNotify();

    try {
      final session = StudySessionModel(
        id: startedAt.microsecondsSinceEpoch.toString(),
        habitId: '',
        habitName: '',
        startedAt: startedAt,
        completedAt: completedAt.isBefore(startedAt) ? startedAt : completedAt,
        durationMinutes: duration,
        isCompleted: true,
        segments: sessionSegments,
      );

      await _repository.saveSession(session, uid: _uid);

      if (_disposed) return;

      _sessionStartedAt = null;
      _activeSegmentStart = null;
      _segments = [];

      await _repository.clearTimerState(uid: _uid);

      if (_disposed) return;

      await loadSessionHistory();
      await loadStatistics();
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
