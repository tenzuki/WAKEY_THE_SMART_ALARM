import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/ritual_model.dart';
import 'package:wakey/features/rituals/rituals_controller.dart';
import 'package:wakey/ui/widgets/primary_button.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class AddEditRitualScreen extends ConsumerStatefulWidget {
  const AddEditRitualScreen({super.key});
  static const route = '/ritual-form';

  @override
  ConsumerState<AddEditRitualScreen> createState() =>
      _AddEditRitualScreenState();
}

class _AddEditRitualScreenState extends ConsumerState<AddEditRitualScreen> {
  bool _isInit = false;
  RitualModel? _existing;
  late TimeOfDay _time;
  late final TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _time = const TimeOfDay(hour: 7, minute: 0);
    _titleController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      return;
    }
    _existing = ModalRoute.of(context)?.settings.arguments as RitualModel?;
    if (_existing != null) {
      _titleController.text = _existing!.title;
      _time = _parseTime(_existing!.time);
    }
    _isInit = true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(alwaysUse24HourFormat: false),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      return;
    }

    final timeStr = DateFormat(
      'hh : mm a',
    ).format(DateTime(2026, 1, 1, _time.hour, _time.minute));
    final notifier = ref.read(ritualsControllerProvider.notifier);

    if (_existing == null) {
      await notifier.addRitual(title, timeStr);
    } else {
      await notifier.updateRitual(
        id: _existing!.id,
        title: title,
        time: timeStr,
      );
    }

    if (!mounted) {
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat(
      'hh : mm a',
    ).format(DateTime(2026, 1, 1, _time.hour, _time.minute));

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      ),
                      Expanded(
                        child: Text(
                          _existing == null ? 'Add Ritual' : 'Edit Ritual',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        onPressed: _save,
                        icon: const Icon(Icons.check, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                    children: [
                      GestureDetector(
                        onTap: _pickTime,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            children: [
                              Text(
                                timeStr,
                                style: Theme.of(context).textTheme.headlineLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 48,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Tap to pick time',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: 'Ritual Name',
                          hintText: 'e.g. Drink Water, Read a book',
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.divider,
                            ),
                          ),
                        ),
                        autofocus: _existing == null,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Rituals repeat every day automatically.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: PrimaryButton(
          label: _existing == null ? 'Save Ritual' : 'Update Ritual',
          onPressed: _save,
        ),
      ),
    );
  }

  TimeOfDay _parseTime(String timeStr) {
    try {
      final dt = DateFormat('hh : mm a').parse(timeStr);
      return TimeOfDay(hour: dt.hour, minute: dt.minute);
    } catch (_) {
      return const TimeOfDay(hour: 7, minute: 0);
    }
  }
}
