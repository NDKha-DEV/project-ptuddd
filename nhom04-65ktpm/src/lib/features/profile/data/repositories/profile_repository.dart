import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile_model.dart';

abstract class ProfileTable {
  Future<Map<String, dynamic>?> select(String id);

  Future<void> insert(String id);

  Future<void> update(String id, Map<String, dynamic> values);
}

class SupabaseProfileTable implements ProfileTable {
  SupabaseProfileTable(this._client);

  static const tableName = 'profiles';

  final SupabaseClient _client;

  @override
  Future<Map<String, dynamic>?> select(String id) async {
    final row = await _client
        .from(tableName)
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  @override
  Future<void> insert(String id) async {
    await _client.from(tableName).upsert(
          {'id': id},
          onConflict: 'id',
          ignoreDuplicates: true,
        );
  }

  @override
  Future<void> update(String id, Map<String, dynamic> values) async {
    await _client.from(tableName).update(values).eq('id', id);
  }
}

class ProfileRepository {
  ProfileRepository({
    this.supabaseReady = false,
    SupabaseClient? databaseClient,
    ProfileTable? profileTable,
    String? Function()? currentUserId,
  })  : _client = databaseClient,
        _table = profileTable,
        _currentUserId = currentUserId ?? _defaultCurrentUserId;

  static const _fields = {
    'fullName': 'full_name',
    'studentClass': 'student_class',
    'examDate': 'exam_date',
    'currentLevel': 'current_level',
    'dailyGoalMinutes': 'daily_goal_minutes',
  };

  final bool supabaseReady;
  final SupabaseClient? _client;
  final ProfileTable? _table;
  final String? Function() _currentUserId;

  ProfileTable get _profileTable {
    final table = _table;
    if (table != null) return table;

    final client = _client ?? (supabaseReady ? _safeSupabaseClient() : null);
    if (client == null) {
      throw StateError('Chưa cấu hình Supabase.');
    }
    return SupabaseProfileTable(client);
  }

  static SupabaseClient? _safeSupabaseClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static String? _defaultCurrentUserId() {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  String _resolveUserId(String? userId) {
    final uid = (userId ?? _currentUserId())?.trim();
    if (uid == null || uid.isEmpty) {
      throw StateError('Không có phiên đăng nhập.');
    }
    return uid;
  }

  Future<Profile?> fetchProfile({String? userId}) async {
    final uid = _resolveUserId(userId);
    final row = await _profileTable.select(uid);
    return row == null ? null : Profile.fromJson(row);
  }

  Future<Profile> loadOrCreateProfile({String? userId}) async {
    final existing = await fetchProfile(userId: userId);
    if (existing != null) return existing;

    final uid = _resolveUserId(userId);
    await _profileTable.insert(uid);
    final created = await fetchProfile(userId: uid);
    if (created == null) {
      throw StateError('Không thể tạo hồ sơ người dùng.');
    }
    return created;
  }

  Future<Profile> updateProfile(
    Map<String, dynamic> changes, {
    String? userId,
  }) async {
    final payload = _normalizeChanges(changes);
    if (payload.isEmpty) {
      throw ArgumentError.value(changes, 'changes', 'Không có field hợp lệ');
    }

    final uid = _resolveUserId(userId);
    await _profileTable.update(uid, payload);

    final updated = await fetchProfile(userId: uid);
    if (updated == null) {
      throw StateError('Không tìm thấy hồ sơ sau khi cập nhật.');
    }
    return updated;
  }

  Map<String, dynamic> _normalizeChanges(Map<String, dynamic> changes) {
    final payload = <String, dynamic>{};
    for (final entry in changes.entries) {
      final column = _fields[entry.key];
      if (column == null) {
        throw ArgumentError.value(entry.key, 'changes', 'Field không hợp lệ');
      }
      payload[column] = _normalizeValue(entry.key, entry.value);
    }
    return payload;
  }

  Object? _normalizeValue(String field, Object? value) {
    switch (field) {
      case 'fullName':
      case 'studentClass':
      case 'currentLevel':
        if (value != null && value is! String) {
          throw ArgumentError.value(value, field, 'Kiểu dữ liệu không hợp lệ');
        }
        return value;
      case 'examDate':
        final date = Profile.parsePostgresDate(value);
        if (value != null && date == null) {
          throw ArgumentError.value(value, field, 'Ngày không hợp lệ');
        }
        return date == null ? null : Profile.formatPostgresDate(date);
      case 'dailyGoalMinutes':
        if (value is! int || value <= 0) {
          throw ArgumentError.value(
            value,
            field,
            'Số phút phải là số nguyên dương',
          );
        }
        return value;
      default:
        throw ArgumentError.value(field, 'changes', 'Field không hợp lệ');
    }
  }
}
