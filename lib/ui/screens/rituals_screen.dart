import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/features/monetization/monetization_controller.dart';
import 'package:wakey/features/rituals/rituals_controller.dart';
import 'package:wakey/ui/screens/add_edit_ritual_screen.dart';
import 'package:wakey/ui/widgets/ad_banner_slot.dart';
import 'package:wakey/ui/widgets/grandma_character_widget.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class RitualsScreen extends ConsumerStatefulWidget {
  const RitualsScreen({super.key});
  static const route = '/rituals';

  @override
  ConsumerState<RitualsScreen> createState() => _RitualsScreenState();
}

class _RitualsScreenState extends ConsumerState<RitualsScreen> {
  @override
  Widget build(BuildContext context) {
    final monetization = ref.watch(monetizationControllerProvider);
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
              child: Column(
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/reference/header_logo.png',
                        height: 28,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Rituals',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, child) {
                        final rituals = ref.watch(ritualsControllerProvider);
                        final doneCount = rituals.where((r) => r.done).length;
                        final total = rituals.length;

                        if (total == 0) return const _EmptyRitualsState();

                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CircularProgressIndicator(
                                          value: doneCount / total,
                                          strokeWidth: 5,
                                          color: AppColors.success,
                                          backgroundColor:
                                              AppColors.surfaceSoft,
                                        ),
                                        Text(
                                          '$doneCount',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13,
                                            color: AppColors.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$doneCount of $total rituals done today',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        if (doneCount == total)
                                          const Text(
                                            'All done! Great morning!',
                                            style: TextStyle(
                                              color: AppColors.success,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView.separated(
                                itemCount: rituals.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final ritual = rituals[index];
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.divider,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () {
                                            ref
                                                .read(
                                                  ritualsControllerProvider
                                                      .notifier,
                                                )
                                                .toggleRitual(ritual.id);
                                          },
                                          icon: Icon(
                                            ritual.done
                                                ? Icons.check_circle
                                                : Icons.radio_button_unchecked,
                                            color: ritual.done
                                                ? AppColors.success
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                ritual.title,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyLarge
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                ritual.time,
                                                style: const TextStyle(
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Edit',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () {
                                            Navigator.pushNamed(
                                              context,
                                              AddEditRitualScreen.route,
                                              arguments: ritual,
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.edit_rounded,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () {
                                            ref
                                                .read(
                                                  ritualsControllerProvider
                                                      .notifier,
                                                )
                                                .removeRitual(ritual.id);
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: AppColors.angry,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (!monetization.adsRemoved)
                    const AdBannerSlot(
                      customWidth: 470,
                      customHeight: 70,
                      marginTop: 16,
                      marginBottom: 24,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const SizedBox.shrink(),
    );
  }
}

class _EmptyRitualsState extends StatefulWidget {
  const _EmptyRitualsState();

  @override
  State<_EmptyRitualsState> createState() => _EmptyRitualsStateState();
}

class _EmptyRitualsStateState extends State<_EmptyRitualsState>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bob;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _bob = Tween<double>(
      begin: -8,
      end: 8,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bob,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _bob.value),
              child: child,
            ),
            child: const GrandmaCharacterWidget(
              state: GrandmaState.calm,
              height: 160,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No rituals yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Use + in the lower dock to add your first ritual.',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
