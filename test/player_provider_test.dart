import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/providers/player_provider.dart';

void main() {
  group('PlayerNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();

      addTearDown(container.dispose);
    });

    test('starts with the default Player state', () {
      final player = container.read(playerProvider).player;

      expect(player.exp, 0);
      expect(player.level, 1);
      expect(player.totalExpEarned, 0);
    });

    test('calculates EXP required for the next level', () {
      final notifier = container.read(playerProvider);

      expect(notifier.expToNextLevel, 100);
    });

    test('calculates initial level progress', () {
      final notifier = container.read(playerProvider);

      expect(notifier.levelProgress, 0);
    });

    test('awards EXP to the player', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(50);

      expect(notifier.player.exp, 50);
      expect(notifier.player.level, 1);
      expect(notifier.player.totalExpEarned, 50);
    });

    test('levels up when the required EXP is reached', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(100);

      expect(notifier.player.exp, 0);
      expect(notifier.player.level, 2);
      expect(notifier.player.totalExpEarned, 100);
    });

    test('preserves remaining EXP after leveling up', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(150);

      expect(notifier.player.exp, 50);
      expect(notifier.player.level, 2);
      expect(notifier.player.totalExpEarned, 150);
    });

    test('handles multiple level-ups from a single EXP award', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(350);

      expect(notifier.player.exp, 50);
      expect(notifier.player.level, 3);
      expect(notifier.player.totalExpEarned, 350);
    });

    test('updates level progress correctly', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(50);

      expect(notifier.levelProgress, 0.5);
    });

    test('accumulates total EXP across multiple awards', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(50);
      notifier.addExp(75);

      expect(notifier.player.exp, 25);
      expect(notifier.player.level, 2);
      expect(notifier.player.totalExpEarned, 125);
    });

    test('does not award zero EXP', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(0);

      expect(notifier.player.exp, 0);
      expect(notifier.player.level, 1);
      expect(notifier.player.totalExpEarned, 0);
    });

    test('does not award negative EXP', () {
      final notifier = container.read(playerProvider);

      notifier.addExp(-50);

      expect(notifier.player.exp, 0);
      expect(notifier.player.level, 1);
      expect(notifier.player.totalExpEarned, 0);
    });
  });
}
