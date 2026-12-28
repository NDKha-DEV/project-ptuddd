import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/exercise_attempt.dart';

/// Lưu lịch sử làm bài trên Supabase (`exercise_attempts`) và cache local.
class AttemptRepository {
  AttemptRepository({
    SharedPreferences? prefs,
    SupabaseClient? client,
    this.supabaseReady = true,
  }) : _prefs = prefs,
       _injectedClient = client;

  final bool supabaseReady;

  /// Giữ tối đa chừng này lần làm gần nhất để không phình bộ nhớ.
  static const maxAttempts = 200;
  static const _table = 'exercise_attempts';

  final SupabaseClient? _injectedClient;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  SupabaseClient? get _supabase {
    if (_injectedClient != null) return _injectedClient;
    if (!supabaseReady) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  bool _useRemote(String uid) =>
      uid.isNotEmpty && uid != 'local' && _supabase != null;

  String _key(String uid) => 'm3_attempts_$uid';

  /// Lịch sử mới nhất trước.
  Future<List<ExerciseAttempt>> loadAll(String uid) async {
    if (!_useRemote(uid)) {
      return _loadLocal(uid);
    }

    final rows = await _supabase!
        .from(_table)
        .select('payload')
        .eq('user_id', uid)
        .order('completed_at', ascending: false)
        .limit(maxAttempts);

    final attempts = [
      for (final row in rows)
        ExerciseAttempt.fromJson(
          Map<String, dynamic>.from(row['payload'] as Map),
        ),
    ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    await _writeLocal(uid, attempts);
    return attempts;
  }

  Future<void> save(String uid, ExerciseAttempt attempt) async {
    if (_useRemote(uid)) {
      await _supabase!.from(_table).insert({
        'user_id': uid,
        'id': attempt.id,
        'exercise_id': attempt.exerciseId,
        'set_id': attempt.setId,
        'skill': attempt.skillKey,
        'score_percent': attempt.scorePercent,
        'started_at': attempt.startedAt.toUtc().toIso8601String(),
        'completed_at': attempt.completedAt.toUtc().toIso8601String(),
        'payload': attempt.toJson(),
      });
    }

    final attempts = await _loadLocal(uid)
      ..removeWhere((a) => a.id == attempt.id)
      ..insert(0, attempt);
    await _writeLocal(uid, attempts);
  }

  Future<void> clear(String uid) async {
    await (await _store).remove(_key(uid));
  }

  Future<List<ExerciseAttempt>> _loadLocal(String uid) async {
    final raw = (await _store).getString(_key(uid));
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          ExerciseAttempt.fromJson(Map<String, dynamic>.from(item as Map)),
      ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    } on FormatException {
      return [];
    }
  }

  Future<void> _writeLocal(String uid, List<ExerciseAttempt> attempts) async {
    final kept = attempts.take(maxAttempts).map((a) => a.toJson()).toList();
    await (await _store).setString(_key(uid), jsonEncode(kept));
  }
}
