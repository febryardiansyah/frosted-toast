import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_toast/frosted_toast.dart';

const _duration = Duration(seconds: 3);

Future<BuildContext> _pumpApp(WidgetTester tester) async {
  late BuildContext appContext;
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => FrostedToastOverlay(child: child!),
      home: Builder(
        builder: (context) {
          appContext = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return appContext;
}

/// Pumps enough frames (500ms in total) for a slide animation
/// and its completion callback to finish.
Future<void> _settleAnimation(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Waits until the auto dismiss of a toast has fired and its animation finished.
Future<void> _waitAutoDismiss(WidgetTester tester) async {
  await tester.pump(_duration);
  await _settleAnimation(tester);
}

void _show(BuildContext context, String message) {
  FrostedToastService.showToast(
    context,
    options: FrostedToastOptions(
      message: message,
      alignment: Alignment.topCenter,
      duration: _duration,
    ),
  );
}

void main() {
  testWidgets('shows a toast and auto dismisses it', (tester) async {
    final context = await _pumpApp(tester);

    _show(context, 'A');
    await _settleAnimation(tester);
    expect(find.text('A'), findsOneWidget);

    await _waitAutoDismiss(tester);
    expect(find.text('A'), findsNothing);
  });

  testWidgets('replacing a visible toast removes the old one', (tester) async {
    final context = await _pumpApp(tester);

    _show(context, 'A');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    _show(context, 'B');
    await _settleAnimation(tester);

    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);

    await _waitAutoDismiss(tester);
    expect(find.text('B'), findsNothing);
  });

  testWidgets('rapid calls leave only the latest toast', (tester) async {
    final context = await _pumpApp(tester);

    for (var i = 0; i < 5; i++) {
      _show(context, 'toast $i');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _settleAnimation(tester);

    for (var i = 0; i < 4; i++) {
      expect(find.text('toast $i'), findsNothing);
    }
    expect(find.text('toast 4'), findsOneWidget);

    await _waitAutoDismiss(tester);
    expect(find.text('toast 4'), findsNothing);
  });

  testWidgets('calls within the same frame leave only the latest toast',
      (tester) async {
    final context = await _pumpApp(tester);

    _show(context, 'A');
    _show(context, 'B');
    await _settleAnimation(tester);

    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);

    await _waitAutoDismiss(tester);
    expect(find.text('B'), findsNothing);
  });

  testWidgets('calling dismissToast before showToast does not break state',
      (tester) async {
    final context = await _pumpApp(tester);

    _show(context, 'A');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    FrostedToastService.dismissToast();
    _show(context, 'B');
    await _settleAnimation(tester);

    expect(find.text('A'), findsNothing);
    expect(find.text('B'), findsOneWidget);

    await _waitAutoDismiss(tester);
    expect(find.text('B'), findsNothing);
  });

  testWidgets(
      'auto dismiss timer of a closed toast does not affect the next toast',
      (tester) async {
    final context = await _pumpApp(tester);

    _show(context, 'A'); // A's auto dismiss is scheduled at 3.0s
    await _settleAnimation(tester); // 0.5s

    await tester.tap(find.byIcon(Icons.close));
    await _settleAnimation(tester); // 1.0s
    expect(find.text('A'), findsNothing);

    _show(context, 'B'); // B's auto dismiss is scheduled at 4.0s
    await _settleAnimation(tester); // 1.5s

    // Past A's original auto dismiss time, B must still be visible.
    await tester.pump(const Duration(seconds: 2)); // 3.5s
    await _settleAnimation(tester); // 4.0s (just before B's dismiss fires)
    expect(find.text('B'), findsOneWidget);

    await _waitAutoDismiss(tester);
    expect(find.text('B'), findsNothing);
  });
}
