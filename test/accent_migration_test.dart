import 'package:flutter_test/flutter_test.dart';
import 'package:savings_circle/core/store/app_store.dart';
import 'package:savings_circle/core/theme/app_theme.dart';

/// A user who installed before the sand-terracotta design has a stored state
/// with no accent key. Loading it must give the current accent, not the teal the
/// app used to ship: teal on cream reads as a bug.
void main() {
  test('a stored state with no accent key loads the terracotta accent', () {
    final state = AppState.fromJson({'circles': <dynamic>[]});
    expect(state.accentColor, AppColors.terracotta.toARGB32());
    expect(state.accentColor, isNot(0xFF00796B));
  });

  test('a chosen accent survives the load', () {
    const chosen = 0xFF4A2C4A;
    final state = AppState.fromJson({'circles': <dynamic>[], 'accent': chosen});
    expect(state.accentColor, chosen);
  });

  test('a state written before the key round-trips to the same accent', () {
    final loaded = AppState.fromJson({'circles': <dynamic>[]});
    final again = AppState.fromJson(loaded.toJson());
    expect(again.accentColor, loaded.accentColor);
  });
}
