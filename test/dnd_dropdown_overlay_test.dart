import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/widgets/dnd_dropdown.dart';

Widget _app(Widget home, {NavigatorObserver? observer}) {
  return MaterialApp(
    theme: DndTheme.dark(),
    navigatorObservers: [?observer],
    home: home,
  );
}

class _RecordingNavigatorObserver extends NavigatorObserver {
  int pushes = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

Widget _dropdownDialog({
  required Key boundsKey,
  double boundsHeight = 320,
  double topSpacer = 0,
  ValueChanged<String?>? onChanged,
}) {
  return AlertDialog(
    title: const Text('Tracker'),
    content: SizedBox(
      width: 320,
      child: DndDropdownBounds(
        key: boundsKey,
        child: SizedBox(
          height: boundsHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topSpacer),
              DndDropdownButtonFormField<String>(
                key: const ValueKey('reset-dropdown'),
                initialValue: 'never',
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'never', child: Text('Never')),
                  DropdownMenuItem(value: 'long', child: Text('Long Rest')),
                  DropdownMenuItem(value: 'short', child: Text('Short Rest')),
                ],
                decoration: const InputDecoration(labelText: 'Reset'),
                onChanged: onChanged ?? (_) {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('dialog dropdown renders inside dialog content without a route', (
    tester,
  ) async {
    final observer = _RecordingNavigatorObserver();
    String? selected = 'never';
    const boundsKey = ValueKey('dialog-bounds');

    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => StatefulBuilder(
                    builder: (context, setState) => _dropdownDialog(
                      boundsKey: boundsKey,
                      onChanged: (value) {
                        setState(() => selected = value);
                      },
                    ),
                  ),
                );
              },
              child: const Text('Open dialog'),
            ),
          ),
        ),
        observer: observer,
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    final pushesAfterDialog = observer.pushes;

    await tester.tap(find.byKey(const ValueKey('reset-dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsOneWidget);
    expect(observer.pushes, pushesAfterDialog);

    final dialogBounds = tester.getRect(find.byKey(boundsKey));
    final menuRect = tester.getRect(
      find.byKey(const ValueKey('dnd-dropdown-menu')),
    );
    expect(menuRect.left, greaterThanOrEqualTo(dialogBounds.left - 0.5));
    expect(menuRect.right, lessThanOrEqualTo(dialogBounds.right + 0.5));
    expect(menuRect.top, greaterThanOrEqualTo(dialogBounds.top - 0.5));
    expect(menuRect.bottom, lessThanOrEqualTo(dialogBounds.bottom + 0.5));

    final optionRect = tester.getRect(find.text('Long Rest'));
    expect(optionRect.left - menuRect.left, closeTo(14, 0.6));

    final triggerRect = tester.getRect(
      find.byKey(const ValueKey('reset-dropdown')),
    );
    expect(menuRect.top, greaterThanOrEqualTo(triggerRect.bottom - 0.5));
    expect(menuRect.width, closeTo(triggerRect.width, 0.5));

    await tester.tap(find.text('Long Rest'));
    await tester.pumpAndSettle();
    expect(selected, 'long');
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsNothing);
    expect(find.text('Long Rest'), findsOneWidget);
    expect(find.text('Never'), findsNothing);
  });

  testWidgets('dialog dropdown closes on outside tap and Escape', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) =>
                      _dropdownDialog(boundsKey: const ValueKey('bounds')),
                );
              },
              child: const Text('Open dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reset-dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsNothing);
    expect(find.text('Tracker'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('reset-dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsNothing);
    expect(find.text('Tracker'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('reset-dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dnd-dropdown-menu')), findsNothing);
    expect(find.text('Tracker'), findsOneWidget);
  });

  testWidgets('dialog dropdown flips above the trigger near the bottom', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => _dropdownDialog(
                    boundsKey: const ValueKey('dialog-bounds'),
                    boundsHeight: 300,
                    topSpacer: 196,
                  ),
                );
              },
              child: const Text('Open dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reset-dropdown')));
    await tester.pumpAndSettle();

    final dialogBounds = tester.getRect(
      find.byKey(const ValueKey('dialog-bounds')),
    );
    final triggerRect = tester.getRect(
      find.byKey(const ValueKey('reset-dropdown')),
    );
    final menuRect = tester.getRect(
      find.byKey(const ValueKey('dnd-dropdown-menu')),
    );

    expect(menuRect.bottom, lessThanOrEqualTo(triggerRect.top));
    expect(menuRect.top, greaterThanOrEqualTo(dialogBounds.top - 0.5));
    expect(menuRect.bottom, lessThanOrEqualTo(dialogBounds.bottom + 0.5));
  });
}
