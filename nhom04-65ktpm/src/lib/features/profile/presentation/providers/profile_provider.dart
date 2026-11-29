import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/profile_model.dart';
import '../../data/repositories/profile_repository.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({required ProfileRepository profileRepository})
      : _repository = profileRepository;

  final ProfileRepository _repository;

  String? _uid;
  Profile? _profile;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  int _generation = 0;

  String? get uid => _uid;
  Profile? get profile => _profile;
  bool get hasProfile => _profile != null;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> syncUid(String? nextUid) async {
    final trimmed = nextUid?.trim() ?? '';
    if (trimmed.isEmpty) {
      _clearProfile();
      return;
    }
    if (trimmed == _uid) return;

    _uid = trimmed;
    await refresh();
  }

  Future<void> refresh() async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      _errorMessage = 'Không có phiên đăng nhập.';
      notifyListeners();
      return;
    }

    final generation = ++_generation;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profile = await _repository.loadOrCreateProfile(userId: uid);
      if (!_isCurrent(uid, generation)) return;
      _profile = profile;
    } catch (e) {
      if (!_isCurrent(uid, generation)) return;
      _errorMessage = 'Không thể tải hồ sơ: ${_message(e)}';
    } finally {
      if (_isCurrent(uid, generation)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<Profile?> updateProfile(Map<String, dynamic> changes) async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      _errorMessage = 'Không có phiên đăng nhập.';
      notifyListeners();
      return null;
    }
    if (_isSaving) return null;

    final generation = _generation;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateProfile(changes, userId: uid);
      if (!_isCurrent(uid, generation)) return null;
      _profile = updated;
      return updated;
    } catch (e) {
      if (!_isCurrent(uid, generation)) return null;
      _errorMessage = 'Không thể cập nhật hồ sơ: ${_message(e)}';
      return null;
    } finally {
      if (_isCurrent(uid, generation)) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  void _clearProfile() {
    _generation++;
    _uid = null;
    _profile = null;
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    notifyListeners();
  }

  bool _isCurrent(String uid, int generation) =>
      _uid == uid && _generation == generation;

  String _message(Object error) {
    if (error is StateError) return error.message;
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Dữ liệu không hợp lệ.';
    }
    if (error is PostgrestException) return error.message;
    return error.toString();
  }
}
