import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:wakey/core/utils/app_colors.dart';
import 'package:wakey/data/models/personality_state.dart';

final personalityProvider = Provider.family<PersonalityUi, PersonalityState>((
  ref,
  state,
) {
  switch (state) {
    case PersonalityState.calm:
      return const PersonalityUi(
        state: PersonalityState.calm,
        backgroundColor: AppColors.calm,
      );
    case PersonalityState.angry:
      return const PersonalityUi(
        state: PersonalityState.angry,
        backgroundColor: AppColors.angry,
      );
    case PersonalityState.superAngry:
      return const PersonalityUi(
        state: PersonalityState.superAngry,
        backgroundColor: AppColors.superAngry,
      );
  }
});

class PersonalityUi {
  const PersonalityUi({required this.state, required this.backgroundColor});

  final PersonalityState state;
  final Color backgroundColor;
}
