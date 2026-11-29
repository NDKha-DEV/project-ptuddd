import 'package:flutter/material.dart';
import '../../domain/models/daily_goal.dart';

class GoalSettingDialog extends StatefulWidget {
  final DailyGoal initialGoal;
  final Function(GoalType, int) onSave;

  const GoalSettingDialog({
    super.key,
    required this.initialGoal,
    required this.onSave,
  });

  static void show(BuildContext context, {required DailyGoal initialGoal, required Function(GoalType, int) onSave}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GoalSettingDialog(initialGoal: initialGoal, onSave: onSave),
    );
  }

  @override
  State<GoalSettingDialog> createState() => _GoalSettingDialogState();
}

class _GoalSettingDialogState extends State<GoalSettingDialog> {
  late GoalType _selectedType;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialGoal.type;
    _controller = TextEditingController(text: widget.initialGoal.value.toString());
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomPadding),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 24),
          const Text('Thiết lập mục tiêu ngày', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          const Text('Chọn mục tiêu học tập phù hợp với bạn.', style: TextStyle(color: Color(0xFF64748B))),
          const SizedBox(height: 24),
          SegmentedButton<GoalType>(
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: const Color(0xFFEEF2FF),
              selectedForegroundColor: const Color(0xFF4F46E5),
              side: const BorderSide(color: Color(0xFFE8EDF5)),
            ),
            segments: const [
              ButtonSegment(value: GoalType.sessions, label: Text('Số bài')),
              ButtonSegment(value: GoalType.minutes, label: Text('Số phút')),
            ],
            selected: {_selectedType},
            onSelectionChanged: (newSelection) {
              setState(() {
                _selectedType = newSelection.first;
                // Update controller with sensible default if changing types
                if (_selectedType == GoalType.sessions) {
                  _controller.text = '5';
                } else {
                  _controller.text = '30';
                }
              });
            },
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: _selectedType == GoalType.sessions ? 'Số bài học' : 'Số phút học',
              hintText: 'Nhập con số...',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              prefixIcon: Icon(_selectedType == GoalType.sessions ? Icons.auto_stories : Icons.timer, color: const Color(0xFF4F46E5)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Gợi ý nhanh:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _selectedType == GoalType.sessions
              ? [1, 3, 5, 10].map((v) => _buildQuickChip(v)).toList()
              : [15, 30, 45, 60].map((v) => _buildQuickChip(v)).toList(),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                final value = int.tryParse(_controller.text) ?? widget.initialGoal.value;
                widget.onSave(_selectedType, value);
                Navigator.pop(context);
              },
              child: const Text('Cập nhật mục tiêu'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(int value) {
    return ActionChip(
      label: Text(value.toString()),
      onPressed: () => setState(() => _controller.text = value.toString()),
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFE8EDF5)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
