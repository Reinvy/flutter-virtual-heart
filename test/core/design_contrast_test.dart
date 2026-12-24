// Unit test — kontras token warna multi-tema (DESIGN §1–2, WCAG AA 4.5:1 & 1.4.11 3.0:1).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/design/mood_visuals.dart';
import 'package:virtual_heart/core/design/tokens/app_colors.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/mood_state.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('kontras token di seluruh 8 palet (4 tema × Light/Dark)', () {
    for (final style in AppThemeStyle.values) {
      for (final brightness in Brightness.values) {
        final palette = AppPalettes.resolve(style, brightness);
        final label = '${style.name}/${brightness.name}';

        test('$label pasangan warna teks >= 4.5:1 di seluruh permukaan', () {
          final pairs = <String, (Color, Color)>{
            'textPrimary / background': (
              palette.textPrimary,
              palette.background,
            ),
            'textPrimary / surface': (palette.textPrimary, palette.surface),
            'textPrimary / surfaceElevated': (
              palette.textPrimary,
              palette.surfaceElevated,
            ),
            'textSecondary / surface': (palette.textSecondary, palette.surface),
            'textSecondary / background': (
              palette.textSecondary,
              palette.background,
            ),
            'textSecondary / surfaceElevated': (
              palette.textSecondary,
              palette.surfaceElevated,
            ),
            'primaryDeep / background': (
              palette.primaryDeep,
              palette.background,
            ),
            'primaryDeep / surface': (palette.primaryDeep, palette.surface),
            'textOnPrimary / primary': (palette.textOnPrimary, palette.primary),
            'accentDeep / surface': (palette.accentDeep, palette.surface),
            'goldText / surface': (palette.goldText, palette.surface),
            'warning / background': (palette.warning, palette.background),
            'warning / surface': (palette.warning, palette.surface),
            'warning / surfaceElevated': (
              palette.warning,
              palette.surfaceElevated,
            ),
            'success / surface': (palette.success, palette.surface),
            'success / surfaceElevated': (
              palette.success,
              palette.surfaceElevated,
            ),
            'error / surface': (palette.error, palette.surface),
            'error / surfaceElevated': (palette.error, palette.surfaceElevated),
            'bubbleUserOn / userBubbleBg': (
              palette.bubbleUserOn,
              palette.userBubbleBg,
            ),
          };

          pairs.forEach((name, pair) {
            expect(
              _contrast(pair.$1, pair.$2),
              greaterThanOrEqualTo(4.5),
              reason: '$label -> $name',
            );
          });
        });

        test(
          '$label ColorScheme teks >= 4.5:1 & non-teks kontrol WCAG 1.4.11 >= 3.0:1',
          () {
            final theme = brightness == Brightness.light
                ? AppTheme.lightFor(style)
                : AppTheme.darkFor(style);
            final scheme = theme.colorScheme;

            expect(
              _contrast(scheme.onSurfaceVariant, scheme.surface),
              greaterThanOrEqualTo(4.5),
              reason: '$label onSurfaceVariant / surface',
            );

            // SnackBar action contrast on inverseSurface
            final actionColor = theme.snackBarTheme.actionTextColor!;
            expect(
              _contrast(actionColor, scheme.inverseSurface),
              greaterThanOrEqualTo(4.5),
              reason: '$label snackBar actionTextColor / inverseSurface',
            );

            // WCAG 1.4.11 non-text: outline vs surface >= 3.0:1
            expect(
              _contrast(scheme.outline, scheme.surface),
              greaterThanOrEqualTo(3.0),
              reason: '$label outline / surface',
            );

            // WCAG 1.4.11 non-text: Switch OFF thumb vs OFF track >= 3.0:1
            final offThumb = theme.switchTheme.thumbColor!.resolve(const {});
            final offTrack = theme.switchTheme.trackColor!.resolve(const {});
            expect(
              _contrast(offThumb!, offTrack!),
              greaterThanOrEqualTo(3.0),
              reason: '$label switch OFF thumb / track',
            );

            // Switch disabled state differs from enabled state
            final disabledThumb = theme.switchTheme.thumbColor!.resolve({
              WidgetState.disabled,
            });
            expect(disabledThumb, isNot(equals(offThumb)));
          },
        );

        testWidgets('$label semua moodColor >= 4.5:1 pada surface', (
          tester,
        ) async {
          final theme = brightness == Brightness.light
              ? AppTheme.lightFor(style)
              : AppTheme.darkFor(style);
          late Map<MoodType, Color> resolved;
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Builder(
                builder: (ctx) {
                  resolved = {
                    for (final m in MoodType.values) m: moodColor(ctx, m),
                  };
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
          for (final entry in resolved.entries) {
            expect(
              _contrast(entry.value, theme.colorScheme.surface),
              greaterThanOrEqualTo(4.5),
              reason: '$label moodColor(${entry.key.name}) / surface',
            );
          }
          expect(resolved[MoodType.longing], isNot(equals(resolved[MoodType.sad])));
        });
      }
    }
  });
}
