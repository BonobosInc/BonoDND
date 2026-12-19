import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3ELoadingIndicator;
import 'package:material_ui/material_ui.dart';

import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/widgets/dnd_components.dart';

void main() {
  Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
    return MaterialApp(
      locale: locale,
      theme: DndTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('UpdateDownloadDialogContent', () {
    testWidgets('shows indeterminate M3 loading indicator and English text', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                UpdateDownloadDialogContent(loc: AppLocalizations.of(context)!),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final wrapper = tester.widget<DndCircularProgressIndicator>(
        find.byType(DndCircularProgressIndicator),
      );
      expect(wrapper.size, DndSpinnerSize.large);
      final indicator = tester.widget<M3ELoadingIndicator>(
        find.byType(M3ELoadingIndicator),
      );
      expect(indicator.size, 48);
      expect(indicator.color, DndPalette.dark.gold);
      expect(
        find.text('Please wait while the new version is being downloaded.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('shows localized German downloading message', (tester) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                UpdateDownloadDialogContent(loc: AppLocalizations.of(context)!),
          ),
          locale: const Locale('de'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('Bitte warten, die neue Version wird heruntergeladen.'),
        findsOneWidget,
      );
      expect(find.byType(M3ELoadingIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
