import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The time source. Tests override it with a fixed clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The current time, refreshed every 30 seconds so "in 5 min" labels and the
/// feed window stay correct while the screen is open.
final nowProvider = NotifierProvider<NowNotifier, DateTime>(NowNotifier.new);

class NowNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    final timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => state = clock(),
    );
    ref.onDispose(timer.cancel);
    return clock();
  }
}

/// The signed-in student. Auth is out of scope, so it is a fixed id.
final currentUserIdProvider = Provider<String>((ref) => 'me');

/// Provided in main() once the instance has loaded.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider'),
);
