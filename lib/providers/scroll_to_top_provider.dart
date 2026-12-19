import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// Provides shared access to the main screens' scroll controllers.
final scrollToTopProvider = Provider<ScrollToTopController>((ref) {
  return ScrollToTopController();
});

class ScrollToTopController {
  final Map<int, ScrollController> _controllers = {};

  // Registers a screen's scroll controller.
  void register(int index, ScrollController controller) {
    _controllers[index] = controller;
  }

  // Removes a screen's scroll controller when it is disposed.
  void unregister(int index, ScrollController controller) {
    if (identical(_controllers[index], controller)) {
      _controllers.remove(index);
    }
  }

  // Animates the selected screen back to the top.
  void scrollToTop(int index) {
    final controller = _controllers[index];

    if (controller == null || !controller.hasClients) return;

    if (controller.offset <= 0) return;

    controller.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }
}
