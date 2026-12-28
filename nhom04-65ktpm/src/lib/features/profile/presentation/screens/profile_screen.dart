import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/profile_model.dart';
import '../providers/profile_provider.dart';

/// M1 - Hồ sơ sinh viên, mục tiêu B1, cài đặt.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileProvider _profileProvider;
  String? _lastUid;

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _studentClassController = TextEditingController();
  final _examDateController = TextEditingController();
  final _currentLevelController = TextEditingController();
  final _dailyGoalController = TextEditingController();
  DateTime? _examDate;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _profileProvider = context.read<ProfileProvider>();
    _lastUid = _profileProvider.uid;
    _profileProvider.addListener(_handleProviderChanged);
  }

  @override
  void dispose() {
    _profileProvider.removeListener(_handleProviderChanged);
    _fullNameController.dispose();
    _studentClassController.dispose();
    _examDateController.dispose();
    _currentLevelController.dispose();
    _dailyGoalController.dispose();
    super.dispose();
  }

  void _handleProviderChanged() {
    if (!mounted) return;
    final uid = _profileProvider.uid;
    if (uid == _lastUid) return;
    _lastUid = uid;
    if (_isEditing) setState(() => _isEditing = false);
  }

  void _startEditing(Profile profile) {
    setState(() {
      _isEditing = true;
      _fullNameController.text = profile.fullName ?? '';
      _studentClassController.text = profile.studentClass ?? '';
      _examDate = profile.examDate;
      _examDateController.text = _formatDate(_examDate) ?? '';
      _currentLevelController.text = profile.currentLevel ?? '';
      _dailyGoalController.text = profile.dailyGoalMinutes.toString();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final current = _profileProvider.profile;
    if (current == null) return;

    final changes = _buildChanges(current);
    if (changes.isEmpty) {
      setState(() => _isEditing = false);
      return;
    }

    final updated = await _profileProvider.updateProfile(changes);
    if (!mounted) return;

    if (updated == null) return;

    setState(() => _isEditing = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã lưu hồ sơ.')));
  }

  Map<String, dynamic> _buildChanges(Profile current) {
    final changes = <String, dynamic>{};

    final fullName = _nullableText(_fullNameController.text);
    if (fullName != current.fullName) changes['fullName'] = fullName;

    final studentClass = _nullableText(_studentClassController.text);
    if (studentClass != current.studentClass) {
      changes['studentClass'] = studentClass;
    }

    if (_examDate != current.examDate) changes['examDate'] = _examDate;

    final currentLevel = _nullableText(_currentLevelController.text);
    if (currentLevel != current.currentLevel) {
      changes['currentLevel'] = currentLevel;
    }

    final dailyGoalMinutes = int.parse(_dailyGoalController.text.trim());
    if (dailyGoalMinutes != current.dailyGoalMinutes) {
      changes['dailyGoalMinutes'] = dailyGoalMinutes;
    }

    return changes;
  }

  Future<void> _pickExamDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      helpText: 'Chọn ngày thi',
    );
    if (!mounted || picked == null) return;
    setState(() {
      _examDate = DateTime(picked.year, picked.month, picked.day);
      _examDateController.text = _formatDate(_examDate) ?? '';
    });
  }

  void _clearExamDate() {
    setState(() {
      _examDate = null;
      _examDateController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cá nhân'),
        actions: [
          if (_isEditing)
            IconButton(
              key: const Key('profile-cancel-edit'),
              icon: const Icon(Icons.close),
              tooltip: 'Hủy chỉnh sửa',
              onPressed: () => setState(() => _isEditing = false),
            )
          else
            Consumer<ProfileProvider>(
              builder: (context, provider, _) {
                if (!provider.hasProfile || provider.isLoading) {
                  return const SizedBox.shrink();
                }
                return IconButton(
                  key: const Key('profile-edit-appbar'),
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Chỉnh sửa hồ sơ',
                  onPressed: () => _startEditing(provider.profile!),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Consumer<ProfileProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && !provider.hasProfile) {
              return const LoadingView();
            }
            if (provider.errorMessage != null && !provider.hasProfile) {
              return ErrorView(
                message: provider.errorMessage!,
                onRetry: () async {
                  provider.clearError();
                  await provider.refresh();
                },
              );
            }
            final profile = provider.profile;
            if (profile == null) return _buildEmptyState(provider);
            if (_isEditing) return _buildForm(provider);
            return _buildProfile(profile);
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(ProfileProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_off_outlined,
                    size: 30,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  provider.uid == null
                      ? 'Không có phiên đăng nhập.'
                      : 'Chưa có hồ sơ.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: provider.isLoading ? null : provider.refresh,
                  child: const Text('Tải lại'),
                ),
                const SizedBox(height: 16),
                _buildSignOutTile(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfile(Profile profile) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient(context),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hồ sơ sinh viên',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Thông tin ôn luyện chuẩn đầu ra B1 TLU',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.86),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Họ tên',
                    value: profile.fullName,
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.class_outlined,
                    label: 'Lớp',
                    value: profile.studentClass,
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.event_outlined,
                    label: 'Ngày thi',
                    value: _formatDate(profile.examDate),
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.trending_up_rounded,
                    label: 'Trình độ hiện tại',
                    value: profile.currentLevel,
                  ),
                  const Divider(height: 1),
                  _InfoRow(
                    icon: Icons.timer_outlined,
                    label: 'Mục tiêu hằng ngày',
                    value: '${profile.dailyGoalMinutes} phút',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('profile-edit-button'),
            onPressed: () => _startEditing(profile),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Chỉnh sửa hồ sơ'),
          ),
          const SizedBox(height: 14),
          Card(margin: EdgeInsets.zero, child: _buildSignOutTile()),
        ],
      ),
    );
  }

  Widget _buildForm(ProfileProvider provider) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (provider.isSaving) ...[
                  const LinearProgressIndicator(minHeight: 2),
                  const SizedBox(height: 12),
                ],
                if (provider.errorMessage != null) ...[
                  _buildFormError(provider),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  key: const Key('profile-full-name-field'),
                  controller: _fullNameController,
                  enabled: !provider.isSaving,
                  decoration: _fieldDecoration(
                    label: 'Họ tên',
                    icon: Icons.person_outline_rounded,
                    clearKey: const Key('clear-full-name'),
                    onClear: () => _clearText(_fullNameController),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('profile-student-class-field'),
                  controller: _studentClassController,
                  enabled: !provider.isSaving,
                  decoration: _fieldDecoration(
                    label: 'Lớp',
                    icon: Icons.class_outlined,
                    clearKey: const Key('clear-student-class'),
                    onClear: () => _clearText(_studentClassController),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('profile-exam-date-field'),
                  controller: _examDateController,
                  readOnly: true,
                  enabled: !provider.isSaving,
                  onTap: provider.isSaving ? null : _pickExamDate,
                  decoration: _fieldDecoration(
                    label: 'Ngày thi',
                    icon: Icons.event_outlined,
                    clearKey: const Key('clear-exam-date'),
                    onClear: _clearExamDate,
                  ).copyWith(
                    hintText: 'Chưa chọn',
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_examDate != null)
                          IconButton(
                            key: const Key('clear-exam-date'),
                            icon: const Icon(Icons.close),
                            tooltip: 'Xóa ngày thi',
                            onPressed:
                                provider.isSaving ? null : _clearExamDate,
                          ),
                        IconButton(
                          key: const Key('pick-exam-date'),
                          icon: const Icon(Icons.calendar_today_outlined),
                          tooltip: 'Chọn ngày thi',
                          onPressed: provider.isSaving ? null : _pickExamDate,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('profile-current-level-field'),
                  controller: _currentLevelController,
                  enabled: !provider.isSaving,
                  decoration: _fieldDecoration(
                    label: 'Trình độ hiện tại',
                    icon: Icons.trending_up_rounded,
                    clearKey: const Key('clear-current-level'),
                    onClear: () => _clearText(_currentLevelController),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('profile-daily-goal-field'),
                  controller: _dailyGoalController,
                  enabled: !provider.isSaving,
                  keyboardType: TextInputType.number,
                  validator: _validateDailyGoal,
                  decoration: const InputDecoration(
                    labelText: 'Mục tiêu hằng ngày (phút)',
                    prefixIcon: Icon(Icons.timer_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            provider.isSaving
                                ? null
                                : () => setState(() => _isEditing = false),
                        child: const Text('Hủy'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('profile-save-button'),
                        onPressed: provider.isSaving ? null : _save,
                        child: Text(provider.isSaving ? 'Đang lưu...' : 'Lưu'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormError(ProfileProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              provider.errorMessage!,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
          TextButton(
            onPressed: provider.clearError,
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    required Key clearKey,
    required VoidCallback onClear,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: IconButton(
        key: clearKey,
        icon: const Icon(Icons.close),
        tooltip: 'Xóa $label',
        onPressed: onClear,
      ),
    );
  }

  Widget _buildSignOutTile() {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      key: const Key('profile-sign-out'),
      leading: Icon(Icons.logout_rounded, color: scheme.error),
      title: Text(
        'Đăng xuất',
        style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700),
      ),
      onTap: context.read<AuthProvider>().signOut,
    );
  }

  String? _validateDailyGoal(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed <= 0) return 'Nhập số phút dương.';
    return null;
  }

  String? _nullableText(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _clearText(TextEditingController controller) {
    controller.clear();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 19, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value ?? 'Chưa cập nhật',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: value != null ? FontWeight.w600 : FontWeight.normal,
                color: value != null ? scheme.onSurface : scheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String? _formatDate(DateTime? date) =>
    date == null ? null : Profile.formatPostgresDate(date);
