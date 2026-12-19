import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/player.dart';

class PlayerNotifier extends ChangeNotifier {
  // Stores the player's progression.
  Player _player = const Player();

  // Provides read-only access to player data.
  Player get player => _player;

  // Calculates the EXP required to reach the next level.
  int get expToNextLevel => _player.level * 100;

  // Calculates progress toward the next level.
  double get levelProgress {
    if (expToNextLevel == 0) return 0;

    return (_player.exp / expToNextLevel).clamp(0.0, 1.0);
  }

  // Awards EXP to the player and handles level-ups.
  void addExp(int amount) {
    if (amount <= 0) return;

    int remainingExp = _player.exp + amount;
    int currentLevel = _player.level;

    // Continue leveling up while enough EXP is available.
    while (remainingExp >= currentLevel * 100) {
      remainingExp -= currentLevel * 100;
      currentLevel++;
    }

    // Updates the player's progression.
    _player = Player(
      exp: remainingExp,
      level: currentLevel,
      totalExpEarned: _player.totalExpEarned + amount,
    );

    notifyListeners();
  }
}

// Provides shared access to player progression.
final playerProvider = ChangeNotifierProvider<PlayerNotifier>(
  (ref) => PlayerNotifier(),
);
