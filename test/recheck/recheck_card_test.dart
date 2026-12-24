import 'dart:async';

import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/core/theme.dart';
import 'package:clean_and_cool/features/recheck/recheck_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Store store;
  late List<(String, int?)> saves;

  Future<void> openSite() async {
    SharedPreferences.setMockInitialValues({});
    store = Store();
    await store.load();
    await store.setHot(false);
    saves = [];
  }

  Future<void> verify({bool switchReviewer = true}) async {
    await openSite();
    await store.claim('r1');
    await store.done('r1', 'demo-proof');
    await store.verifySite('r1');
    if (switchReviewer) await store.switchUser('sara');
  }

  Future<void> showCard(
    WidgetTester tester, {
    String reportId = 'r1',
    Future<void> Function(String, int?)? onSave,
    RecheckResult? lastCheck,
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme().copyWith(platform: TargetPlatform.android),
      home: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Builder(builder: (context) {
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: RecheckCard(
                store: store,
                reportId: reportId,
                lastCheck: lastCheck,
                onSave: onSave ??
                    (result, count) async => saves.add((result, count)),
              ),
            ),
          );
        }),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pump();
  }

  testWidgets('missing, open and submitted reports have no recheck',
      (tester) async {
    await openSite();
    await showCard(tester, reportId: 'absent');
    expect(find.text('Site recheck'), findsNothing);
    await showCard(tester);
    expect(find.text('Site recheck'), findsNothing);
    await store.claim('r1');
    await store.done('r1', 'demo-proof');
    await tester.pump();
    expect(find.text('Site recheck'), findsNothing);
    await store.verifySite('r1');
    await tester.pump();
    expect(find.text('Site recheck'), findsOneWidget);
    expect(saves, isEmpty);
  });

  testWidgets(
      'lead must hand off to another adult and a heat pause blocks entry',
      (tester) async {
    await verify(switchReviewer: false);
    await showCard(tester);
    expect(find.textContaining('another adult'), findsOneWidget);
    expect(find.textContaining('after the next break'), findsOneWidget);
    expect(find.text('Save recheck'), findsNothing);
    await store.switchUser('sara');
    await tester.pump();
    await tap(tester, 'Returned');
    await store.setHot(true);
    await tester.pump();
    expect(find.textContaining('heat alert'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await store.setHot(false);
    await tester.pump();
    expect(find.text('Save recheck'), findsOneWidget);
    await store.switchUser('muiz');
    await tester.pump();
    expect(find.text('Save recheck'), findsNothing);
    expect(saves, isEmpty);
  });

  testWidgets('absence means Unknown without submitting or assuming a time',
      (tester) async {
    await verify();
    await showCard(tester);
    expect(find.text('Café courtyard'), findsOneWidget);
    expect(find.text('No check yet · Unknown'), findsOneWidget);
    expect(find.textContaining('Checked '), findsNothing);
    await tap(tester, 'Save recheck');
    expect(find.text('Choose a result first.'), findsOneWidget);
    expect(saves, isEmpty);
    await tap(tester, 'Unknown');
    await tap(tester, 'Save recheck');
    expect(saves, [('unknown', null)]);
    expect(find.textContaining('Checked '), findsOneWidget);
    expect(find.textContaining('Litter count'), findsNothing);
  });

  testWidgets('a reviewer switch before the next frame prevents a stale save',
      (tester) async {
    await verify();
    await showCard(tester);
    await tap(tester, 'Clear');
    final submit =
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!;
    await store.switchUser('muiz');
    submit();
    await tester.pump();
    expect(saves, isEmpty);
    expect(find.textContaining('another adult'), findsOneWidget);
  });

  testWidgets('rejects invalid counts without stripping signs or decimals',
      (tester) async {
    await verify();
    await showCard(tester);
    await tap(tester, 'Clear');
    for (final bad in [
      '-1',
      '-0',
      '1.5',
      'words',
      '0xff',
      '999999999999999999999'
    ]) {
      await tester.enterText(find.byType(TextField), bad);
      await tap(tester, 'Save recheck');
      expect(find.textContaining('whole number'), findsOneWidget);
      expect(saves, isEmpty);
    }
    await tester.enterText(find.byType(TextField), '0');
    await tap(tester, 'Save recheck');
    expect(saves, [('clear', 0)]);
    expect(find.textContaining('Litter count · 0'), findsOneWidget);
  });

  testWidgets('rapid taps submit once and only success shows a time',
      (tester) async {
    await verify();
    final before = store.snapshot();
    final pending = Completer<void>();
    await showCard(tester, onSave: (result, count) {
      saves.add((result, count));
      return pending.future;
    });
    await tap(tester, 'Returned');
    await tester.enterText(find.byType(TextField), '12');
    final button = find.text('Save recheck');
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump();
    expect(saves, [('returned', 12)]);
    expect(find.text('Saving…'), findsOneWidget);
    expect(find.textContaining('Checked '), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Returned'), findsOneWidget);
    expect(find.textContaining('Checked '), findsOneWidget);
    expect(find.textContaining('Litter count · 12'), findsOneWidget);
    expect(find.text('Save recheck'), findsNothing);
    expect(store.snapshot(), before);
    expect(store.xp, 0);
  });

  testWidgets(
      'failure keeps the draft and permits a retry without leaking details',
      (tester) async {
    await verify();
    await showCard(tester, onSave: (result, count) async {
      saves.add((result, count));
      if (saves.length == 1) throw Exception('private transport details');
      if (saves.length == 2) {
        throw StateError('Report changed. Review it again.');
      }
    });
    await tap(tester, 'Returned');
    await tester.enterText(find.byType(TextField), '3');
    await tap(tester, 'Save recheck');
    expect(find.textContaining('Try again'), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
    expect(find.textContaining('Checked '), findsNothing);
    expect(find.text('3'), findsOneWidget);
    await tap(tester, 'Save recheck');
    expect(find.text('Report changed. Review it again.'), findsOneWidget);
    await tap(tester, 'Save recheck');
    expect(saves, List.filled(3, ('returned', 3)));
    expect(find.textContaining('Checked '), findsOneWidget);
  });

  testWidgets('a late completion after reset cannot label a replacement site',
      (tester) async {
    await verify();
    final pending = Completer<void>();
    await showCard(tester, onSave: (_, __) => pending.future);
    await tap(tester, 'Clear');
    await tap(tester, 'Save recheck');
    await store.reset();
    await tester.pump();
    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Checked '), findsNothing);
    expect(find.text('Site recheck'), findsNothing);
  });

  testWidgets('360 px with double text and keyboard can scroll to save',
      (tester) async {
    await verify();
    await showCard(tester, scale: 2);
    expect(find.text('Litter count (optional)'), findsOneWidget);
    await tap(tester, 'Returned');
    await tester.enterText(find.byType(TextField), '8');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tap(tester, 'Save recheck');
    expect(saves, [('returned', 8)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the parent can restore a confirmed result with the actual time',
      (tester) async {
    await verify();
    await showCard(tester, lastCheck: (
      outcome: 'clear',
      litterCount: 0,
      checkedAt: DateTime(2026, 7, 4, 9, 42),
    ));
    expect(find.text('Clear'), findsOneWidget);
    expect(find.textContaining('9:42'), findsOneWidget);
    expect(find.text('Save recheck'), findsNothing);
    expect(saves, isEmpty);
  });
}
