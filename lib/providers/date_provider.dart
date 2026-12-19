import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DateNotifier extends ChangeNotifier {
  // Stores the simulated date used throughout the app.
  DateTime _currentDate = DateTime.now();

  // Provides read-only access to the current date.
  DateTime get currentDate => _currentDate;

  // Advances the simulated date by one day.
  void nextDay() {
    _currentDate = _currentDate.add(const Duration(days: 1));
    notifyListeners();
  }

  // Resets the simulated date to the actual current date.
  void resetDate() {
    _currentDate = DateTime.now();
    notifyListeners();
  }
}

// Provides shared access to the current application date.
final dateProvider = ChangeNotifierProvider<DateNotifier>(
  (ref) => DateNotifier(),
);
