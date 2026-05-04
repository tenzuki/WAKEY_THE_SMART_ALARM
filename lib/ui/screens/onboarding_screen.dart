import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/ui/screens/main_shell.dart';
import 'package:wakey/ui/widgets/grandma_character_widget.dart';
import 'package:wakey/ui/widgets/wakey_background.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  static const route = '/onboarding';
  static const _doneKey = 'onboarding_done';

  static Future<bool> isDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_doneKey) ?? false;
  }

  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_doneKey, true);
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _PageData(
      grandmaState: GrandmaState.superAngry,
      title: 'Meet your alarm.',
      subtitle:
          'This is Grandma. She WILL wake you up — and she is NOT happy if you sleep in.',
      accent: AppColors.superAngry,
    ),
    _PageData(
      grandmaState: GrandmaState.angry,
      title: 'No snooze. Ever.',
      subtitle:
          'To silence the alarm you must complete a mission: math, shaking, or memory patterns. No cheating allowed.',
      accent: AppColors.angry,
    ),
    _PageData(
      grandmaState: GrandmaState.calm,
      title: 'Build daily rituals.',
      subtitle:
          'Set habits that ring like gentle alarms each morning. Slide DONE — and watch your streak grow 🔥',
      accent: AppColors.primary,
    ),
  ];

  void _next() {
    if (_page < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await OnboardingScreen.markDone();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, MainShell.route);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: WakeyBackground()),
          Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) => _OnboardingPage(data: _pages[i]),
                ),
              ),
              // Dot indicators + buttons
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    children: [
                      // Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_pages.length, (i) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _page == i ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              color: _page == i
                                  ? _pages[_page].accent
                                  : AppColors.surfaceSoft,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                      // Primary button
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _next,
                          style: FilledButton.styleFrom(
                            backgroundColor: _pages[_page].accent,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            _page == _pages.length - 1
                                ? "Let's go! 🚀"
                                : 'Next',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                      if (_page < _pages.length - 1)
                        TextButton(
                          onPressed: _finish,
                          child: const Text(
                            'Skip',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PageData {
  const _PageData({
    required this.grandmaState,
    required this.title,
    required this.subtitle,
    required this.accent,
  });
  final GrandmaState grandmaState;
  final String title;
  final String subtitle;
  final Color accent;
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});
  final _PageData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GrandmaCharacterWidget(state: data.grandmaState, height: 220),
          const SizedBox(height: 32),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: data.accent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            data.subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textMuted,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
