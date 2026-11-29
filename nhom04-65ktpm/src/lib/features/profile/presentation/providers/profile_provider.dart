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
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.loadOrCreateProfile(userId: uid);
    } catch (e) {
      _errorMessage = 'Không thể tải hồ sơ: ${_message(e)}';
    } finally {
      _isLoading = false;
      notifyListeners();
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

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.updateProfile(changes, userId: uid);
      return _profile;
    } catch (e) {
      _errorMessage = 'Không thể cập nhật hồ sơ: ${_message(e)}';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _clearProfile() {
    _uid = null;
    _profile = null;
    _errorMessage = null;
    notifyListeners();
  }

  String _message(Object error) {
    if (error is StateError) return error.message;
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Dữ liệu không hợp lệ.';
    }
    if (error is PostgrestException) return error.message;
    return error.toString();
  }
}
