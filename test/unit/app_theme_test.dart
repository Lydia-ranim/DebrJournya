import 'package:debrjournya/core/theme/app_colors.dart';
import 'package:debrjournya/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// Seen on a phone: C3's time picker (Material) showed a bright green from
/// the seed colour, not one of the app's tokens.
void main() {
  for (final (name, theme, c) in [
    ('light', AppTheme.light(), AppColors.light),
    ('dark', AppTheme.dark(), AppColors.dark),
  ]) {
    test('$name: Material dialogs and pickers use the app tokens', () {
      final s = theme.colorScheme;
      // Selected hour / minute box, selected day.
      expect(s.primaryContainer, c.greenTile);
      expect(s.onPrimaryContainer, c.textPrimary);
      expect(s.secondaryContainer, c.greenTile);
      expect(s.onSecondaryContainer, c.textPrimary);
      // Dialog background and the clock face.
      expect(s.surfaceContainerHigh, c.surface);
      expect(s.surfaceContainerHighest, c.segmentTrack);
    });
  }
}
