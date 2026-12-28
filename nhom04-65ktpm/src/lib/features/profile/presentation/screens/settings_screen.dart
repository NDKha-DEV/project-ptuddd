import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildAccountCard(auth, profile),
                  const SizedBox(height: 12),
                  _buildProfileEntry(),
                  const SizedBox(height: 20),
                  _sectionLabel('Học tập & Nhắc nhở'),
                  const SizedBox(height: 8),
                  _buildDailyGoalCard(profile),
                  const SizedBox(height: 12),
                  _buildReminderCard(),
                  const SizedBox(height: 20),
                  _buildLogoutCard(auth),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildAccountCard(AuthProvider auth, ProfileProvider profile) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fullName =
        profile.isLoading && !profile.hasProfile
            ? 'Đang tải...'
            : profile.profile?.fullName ?? 'Chưa cập nhật';
    final email = auth.user?.email ?? 'Chưa có thông tin';

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient(context),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KeyedSubtree(
                  key: const Key('settings-full-name'),
                  child: Text(
                    fullName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (profile.profile?.studentClass != null ||
                    profile.profile?.currentLevel != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (profile.profile?.studentClass != null)
                        _HeaderPill(label: profile.profile!.studentClass!),
                      if (profile.profile?.currentLevel != null)
                        _HeaderPill(
                          label: 'Trình độ ${profile.profile!.currentLevel!}',
                        ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 2),
                  Text(
                    'Tài khoản TLU B1 Daily',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileEntry() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: const Key('open-profile'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(Icons.badge_outlined, color: scheme.primary, size: 22),
        ),
        title: const Text(
          'Hồ sơ cá nhân',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text('Xem và chỉnh sửa thông tin sinh viên'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: widget.onOpenProfile,
      ),
    );
  }

  Widget _buildDailyGoalCard(ProfileProvider provider) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = provider.profile?.dailyGoalMinutes;
    final isCustom =
        current != null && !AppConstants.dailyMinuteOptions.contains(current);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.flag_outlined,
                    size: 20,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mục tiêu học mỗi ngày',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              current == null
                  ? provider.isLoading
                      ? 'Đang tải...'
                      : 'Chưa có dữ liệu'
                  : isCustom
                  ? 'Mục tiêu hiện tại: $current phút (ngoài lựa chọn)'
                  : 'Mục tiêu hiện tại: $current phút',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final minutes in AppConstants.dailyMinuteOptions) ...[
                  Expanded(
                    child: ChoiceChip(
                      key: Key('daily-goal-$minutes'),
                      label: Center(child: Text('$minutes phút')),
                      showCheckmark: false,
                      selected: current == minutes,
                      onSelected:
                          provider.isSaving || provider.profile == null
                              ? null
                              : (_) => _setDailyGoal(provider, minutes),
                    ),
                  ),
                  if (minutes != AppConstants.dailyMinuteOptions.last)
                    const SizedBox(width: 8),
                ],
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
                style: TextStyle(color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReminderCard() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final teal = AppTheme.infoColor(context);
    final canPickTime = _reminderEnabled && !_reminderLoading && _uid != null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: teal.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    size: 20,
                    color: teal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Giờ nhắc học',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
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
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            const SizedBox(height: 8),
            Material(
              color: scheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: const Key('reminder-time-tile'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                enabled: canPickTime,
                leading: const Icon(Icons.schedule_outlined),
                title: const Text('Thời gian nhắc'),
                subtitle: Text(
                  _reminderEnabled
                      ? _formatTime(_reminderTime)
                      : 'Nhắc học đang tắt',
                  style: TextStyle(
                    fontWeight:
                        _reminderEnabled ? FontWeight.w700 : FontWeight.normal,
                    color: _reminderEnabled ? scheme.primary : null,
                  ),
                ),
                trailing: const Icon(Icons.access_time_rounded),
                onTap: canPickTime ? _pickReminderTime : null,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Đây chỉ là cấu hình giờ nhắc. Thông báo thực tế sẽ do M5 tích hợp.',
              style: theme.textTheme.bodySmall,
            ),
            if (_reminderError != null) ...[
              const SizedBox(height: 8),
              Text(
                _reminderError!,
                style: TextStyle(color: scheme.error),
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
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: const Key('settings-sign-out'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.logout_rounded,
            color: scheme.onErrorContainer,
            size: 20,
          ),
        ),
        title: Text(
          'Đăng xuất',
          style: TextStyle(
            color: scheme.error,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: scheme.error),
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

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
