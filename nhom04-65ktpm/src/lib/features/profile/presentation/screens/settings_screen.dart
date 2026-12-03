import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _defaultReminderTime = TimeOfDay(hour: 7, minute: 0);

  late final AuthProvider _auth;
  String? _uid;
  bool _reminderLoading = false;
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = _defaultReminderTime;
  String? _reminderError;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _uid = _auth.uid;
    _auth.addListener(_handleAuthChanged);
    _loadReminderSettings();
  }

  @override
  void dispose() {
    _auth.removeListener(_handleAuthChanged);
    super.dispose();
  }

  void _handleAuthChanged() {
    final nextUid = _auth.uid;
    if (nextUid == _uid) return;
    _uid = nextUid;
    setState(() {
      _reminderEnabled = false;
      _reminderTime = _defaultReminderTime;
      _reminderError = null;
      _reminderLoading = nextUid != null;
    });
    _loadReminderSettings();
  }

  Future<void> _loadReminderSettings() async {
    final uid = _uid;
    if (uid == null) {
      if (mounted) setState(() => _reminderLoading = false);
      return;
    }

    setState(() => _reminderLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _uid != uid) return;
      setState(() {
        _reminderEnabled = prefs.getBool(_enabledKey(uid)) ?? false;
        _reminderTime = _parseTime(prefs.getString(_timeKey(uid)));
        _reminderError = null;
        _reminderLoading = false;
      });
    } catch (_) {
      if (!mounted || _uid != uid) return;
      setState(() {
        _reminderError = 'Không thể tải cấu hình nhắc học.';
        _reminderLoading = false;
      });
    }
  }

  Future<void> _setReminderEnabled(bool value) async {
    final uid = _uid;
    if (uid == null) return;
    final previous = _reminderEnabled;

    setState(() => _reminderEnabled = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey(uid), value);
      if (!mounted || _uid != uid) return;
      _showMessage('Đã cập nhật cài đặt nhắc học.');
    } catch (_) {
      if (!mounted || _uid != uid) return;
      setState(() => _reminderEnabled = previous);
      _showMessage('Không thể lưu cài đặt nhắc học.');
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'Chọn giờ nhắc học',
    );
    if (!mounted || picked == null) return;
    setState(() => _reminderTime = picked);
    await _persistReminderTime(picked);
  }

  Future<void> _persistReminderTime(TimeOfDay time) async {
    final uid = _uid;
    if (uid == null) return;
    final previous = _reminderTime;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_timeKey(uid), _formatTime(time));
      if (!mounted || _uid != uid) return;
      _showMessage('Đã lưu giờ nhắc học.');
    } catch (_) {
      if (!mounted || _uid != uid) return;
      setState(() => _reminderTime = previous);
      _showMessage('Không thể lưu giờ nhắc học.');
    }
  }

  Future<void> _setDailyGoal(ProfileProvider provider, int minutes) async {
    if (provider.isSaving || provider.profile?.dailyGoalMinutes == minutes) {
      return;
    }
    final updated = await provider.updateProfile({'dailyGoalMinutes': minutes});
    if (!mounted || updated == null) return;
    _showMessage('Đã lưu mục tiêu học.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: SafeArea(
        child: Consumer2<AuthProvider, ProfileProvider>(
          builder: (context, auth, profile, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildAccountCard(auth, profile),
                  const SizedBox(height: 12),
                  _buildProfileEntry(),
                  const SizedBox(height: 12),
                  _buildDailyGoalCard(profile),
                  const SizedBox(height: 12),
                  _buildReminderCard(),
                  const SizedBox(height: 12),
                  _buildLogoutCard(auth),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAccountCard(AuthProvider auth, ProfileProvider profile) {
    final fullName =
        profile.isLoading && !profile.hasProfile
            ? 'Đang tải...'
            : profile.profile?.fullName ?? 'Chưa cập nhật';

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: const Text('Email'),
              subtitle: Text(auth.user?.email ?? 'Chưa có thông tin'),
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('settings-full-name'),
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Họ tên'),
              subtitle: Text(fullName),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileEntry() {
    return Card(
      child: ListTile(
        key: const Key('open-profile'),
        leading: const Icon(Icons.person_outline),
        title: const Text('Hồ sơ cá nhân'),
        subtitle: const Text('Xem và chỉnh sửa thông tin sinh viên'),
        trailing: const Icon(Icons.chevron_right),
        onTap: widget.onOpenProfile,
      ),
    );
  }

  Widget _buildDailyGoalCard(ProfileProvider provider) {
    final current = provider.profile?.dailyGoalMinutes;
    final isCustom = current != null && !AppConstants.dailyMinuteOptions.contains(current);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.flag_outlined),
                const SizedBox(width: 8),
                const Expanded(child: Text('Mục tiêu học mỗi ngày')),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              current == null
                  ? provider.isLoading
                      ? 'Đang tải...'
                      : 'Chưa có dữ liệu'
                  : isCustom
                      ? 'Mục tiêu hiện tại: $current phút (ngoài lựa chọn)'
                      : 'Mục tiêu hiện tại: $current phút',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final minutes in AppConstants.dailyMinuteOptions)
                  ChoiceChip(
                    key: Key('daily-goal-$minutes'),
                    label: Text('$minutes phút'),
                    selected: current == minutes,
                    onSelected:
                        provider.isSaving || provider.profile == null
                            ? null
                            : (_) => _setDailyGoal(provider, minutes),
                  ),
              ],
            ),
            if (provider.isSaving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(minHeight: 2),
            ],
            if (provider.errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                provider.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReminderCard() {
    final canPickTime = _reminderEnabled && !_reminderLoading && _uid != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_none_outlined),
                const SizedBox(width: 8),
                const Expanded(child: Text('Giờ nhắc học')),
                Switch(
                  key: const Key('reminder-switch'),
                  value: _reminderEnabled,
                  onChanged:
                      _reminderLoading || _uid == null
                          ? null
                          : _setReminderEnabled,
                ),
              ],
            ),
            if (_reminderLoading)
              const LinearProgressIndicator(minHeight: 2),
            ListTile(
              key: const Key('reminder-time-tile'),
              contentPadding: EdgeInsets.zero,
              enabled: canPickTime,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Thời gian nhắc'),
              subtitle: Text(
                _reminderEnabled ? _formatTime(_reminderTime) : 'Nhắc học đang tắt',
              ),
              trailing: const Icon(Icons.access_time),
              onTap: canPickTime ? _pickReminderTime : null,
            ),
            Text(
              'Đây chỉ là cấu hình giờ nhắc. Thông báo thực tế sẽ do M5 tích hợp.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_reminderError != null) ...[
              const SizedBox(height: 8),
              Text(
                _reminderError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              TextButton(
                onPressed: _loadReminderSettings,
                child: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutCard(AuthProvider auth) {
    return Card(
      child: ListTile(
        key: const Key('settings-sign-out'),
        leading: const Icon(Icons.logout),
        title: const Text('Đăng xuất'),
        onTap: auth.signOut,
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _enabledKey(String uid) => 'm1_reminder_enabled_$uid';

  String _timeKey(String uid) => 'm1_reminder_time_$uid';

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  TimeOfDay _parseTime(String? raw) {
    if (raw == null) return _defaultReminderTime;
    final parts = raw.split(':');
    if (parts.length != 2) return _defaultReminderTime;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return _defaultReminderTime;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return _defaultReminderTime;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }
}
