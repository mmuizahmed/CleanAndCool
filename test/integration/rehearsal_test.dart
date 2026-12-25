import 'dart:convert';

import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      '360px rehearsal through all tabs, dated streak, bag receipt, second-adult recheck',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store(parkDemo: true);
    await store.load();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 740);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    int captures = 0;
    await t.pumpWidget(CleanAndCoolApp(
        store: store,
        pick: (_) async {
          final frame = img.Image(width: 24, height: 12);
          frame.clear(img.ColorRgb8(20, ++captures * 70, 90));
          return base64Encode(img.encodeJpg(frame));
        }));
    await t.pumpAndSettle();

    Future<void> tap(String label) async {
      final target = find.text(label).last;
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    Future<void> tab(int index) async {
      await t.tap(find.byKey(ValueKey('tab-$index')));
      await t.pumpAndSettle();
    }

    Future<void> type(Finder field, String data) async {
      await t.ensureVisible(field);
      await t.enterText(field, data);
      await t.pumpAndSettle();
    }

    Future<void> menu(String item) async {
      await t.tap(find.byTooltip('Demo controls'));
      await t.pumpAndSettle();
      await tap(item);
    }

    Future<void> check() async {
      await tap('Only clean, dry demo recyclables');
      await tap('East desk is open and has room');
    }

    expect(find.text('Frere Hall Garden'), findsOneWidget);
    await tap('Water');
    expect(find.text('Garden gate · 80 m'), findsOneWidget);
    await tap('Back to map');
    await tab(4);
    expect(find.text('My Circle'), findsOneWidget);
    await tab(0);
    await menu('End demo heat alert');
    expect(store.hot, isFalse);
    await tab(1);
    await tap('Gallery');
    await tap('Confirm this pin');
    await type(find.byType(TextField).at(2), 'Hall entrance');
    await tap('Submit report');
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(store.reports.first['status'], 'pending');
    await tap('Demo reviewer');
    await check();
    await tap('Approve mission');
    await check();
    await tap('Claim mission');
    await tap('Get my bag');
    await type(find.byType(TextField), 'CC-000184');
    await tap('Assign bag');
    expect(store.bags.single['reportId'], 'r3');
    await tab(2);
    await tap('Gallery');
    await tap('Mark done');
    expect(store.streak, 0);
    await tap('Demo reviewer');
    await tap('Verify site');
    expect(store.streak, 1);
    expect(store.xp, 0);
    await t.tap(find.byTooltip('Your cleanup streak'));
    await t.pumpAndSettle();
    expect(find.text('1-day streak'), findsOneWidget);
    await tap('Got it');
    await tap('Open Circle');
    expect(find.text('My Circle'), findsOneWidget);
    await tab(3);
    await tap('Demo board');
    await type(find.byType(TextField), 'CC-000184');
    for (final step in [
      'Find bag',
      'Confirm handover',
      'Start transit',
      'Confirm receipt'
    ]) {
      await tap(step);
      expect(store.xp, 0);
    }
    for (final item in {
      'pet': '2500',
      'aluminium': '500',
      'cardboard': '2000',
      'rejected': '1000'
    }.entries) {
      await type(find.byKey(ValueKey(item.key)), item.value);
    }
    await tap('Review weights');
    await tap('Verify · 190 XP');
    expect(find.text('5 kg accepted · 190 XP'), findsOneWidget);
    expect(store.xp, 190);
    await menu('Switch to Sara (adult)');
    expect(store.xp, 0);
    expect(store.streak, 0);
    await tab(2);
    await tap('Site recheck');
    await tap('Returned');
    await type(find.byType(TextField), '3');
    await tap('Save recheck');
    expect(find.textContaining('Litter count · 3'), findsOneWidget);
    await t.tapAt(const Offset(8, 12));
    await t.pumpAndSettle();
    await tap('View recheck');
    expect(find.text('Save recheck'), findsNothing);
    final next = Store(parkDemo: true);
    await next.load();
    expect(next.recheck('r3')!.litterCount, 3);
    await next.switchUser('muiz');
    expect(next.streak, 1);
    expect(next.xp, 190);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
