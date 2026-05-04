enum PersonalityState {
  calm,
  angry,
  superAngry;

  String get assetPath {
    switch (this) {
      case PersonalityState.calm:
        return 'assets/reference/clam.png';
      case PersonalityState.angry:
        return 'assets/reference/angry.png';
      case PersonalityState.superAngry:
        return 'assets/reference/super angry.png';
    }
  }

  String get dialogue {
    switch (this) {
      case PersonalityState.calm:
        return 'Good job beta. You woke up on time.';
      case PersonalityState.angry:
        return 'No more excuses. Finish your mission now.';
      case PersonalityState.superAngry:
        return 'You are very late. Move now.';
    }
  }
}
