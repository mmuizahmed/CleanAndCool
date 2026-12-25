import 'dart:convert';

import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/core/theme.dart';
import 'package:clean_and_cool/features/circle/circle_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

Future<Store> _open(WidgetTester tester,
    {ValueChanged<int>? go, double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 740);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final store = Store();
  await store.load();
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: MediaQuery(
      data: MediaQueryData.fromView(tester.view)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: CirclePage(store: store, go: go ?? (_) {}),
        bottomNavigationBar: const SizedBox(height: 74),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return store;
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Demo wipe responds to dragging, correctly shows no streak or XP',
      (tester) async {
    var destination = -1;
    final store = await _open(tester, go: (i) => destination = i);
    expect(find.text('My Circle'), findsOneWidget);
    expect(find.text('0-day streak'), findsOneWidget);
    expect(find.text('Karachi · Illustrated demo'), findsOneWidget);
    final handle = find.byIcon(Icons.unfold_more_rounded);
    final start = tester.getCenter(handle);
    await tester.drag(
        find.byKey(const ValueKey('comparison-slider')), const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, greaterThan(start.dx + 40));
    await _tap(tester, find.byTooltip('Enlarge comparison'));
    await _tap(tester, find.byTooltip('Close comparison'));
    await _tap(tester, find.byTooltip('Invite to my team'));
    await _tap(tester, find.text('Browse missions'));
    expect(destination, 2);
    expect(store.streak, 0);
    expect(store.xp, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Team invite copies a mission ID only, without the site or participants',
      (tester) async {
    final store = await _open(tester, scale: 1.35);
    await store.setHot(false);
    await store.claim('r1');
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _tap(tester, find.byTooltip('Invite to my team'));
    expect(find.text('Invite Sara'), findsOneWidget);
    await _tap(tester, find.text('Copy invite'));
    expect(copied, contains('R1'));
    expect(copied, isNot(contains('Muiz')));
    expect(copied, isNot(contains('Café')));
    expect(find.textContaining('Invite copied.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reactions and notes stay local to the current session and user',
      (tester) async {
    final store = await _open(tester, scale: 1.35);
    final initial = store.snapshot();
    await _tap(tester, find.byTooltip('Like for this session'));
    expect(find.byTooltip('Remove reaction'), findsOneWidget);
    await _tap(tester, find.byTooltip('Private note'));
    await tester.enterText(find.byType(TextFormField), 'Recheck by the bin.');
    await _tap(tester, find.text('Keep note'));
    expect(find.text('Recheck by the bin.'), findsOneWidget);
    expect(store.snapshot(), initial);
    await store.switchUser('sara');
    await tester.pumpAndSettle();
    expect(find.text('Recheck by the bin.'), findsNothing);
    expect(find.byTooltip('Remove reaction'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Private evidence appears only for verified team members, with weighed bag XP',
      (tester) async {
    var destination = -1;
    final store = await _open(tester, go: (i) => destination = i);
    final frame = img.Image(width: 16, height: 16);
    final photo = base64Encode(img.encodeJpg(frame));
    await store.setHot(false);
    final id = await store.report(
        title: 'Rooftop terrace',
        lat: 24.943,
        lng: 67.045,
        photo: photo,
        note: '',
        ai: '');
    await store.review(id, true);
    await store.claim(id);
    await store.issue(id, 'CC-000184');
    await store.done(id, photo);
    await tester.pumpAndSettle();
    expect(find.text('Rooftop terrace'), findsNothing);
    await store.verifySite(id);
    await tester.pumpAndSettle();
    expect(find.text('Rooftop terrace'), findsOneWidget);
    expect(find.text('1-day streak'), findsOneWidget);
    expect(find.text('0 bag XP'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await store.advance('CC-000184');
    }
    await store.weigh('CC-000184',
        pet: 2500, aluminium: 500, cardboard: 2000, rejected: 1000);
    await tester.pumpAndSettle();
    expect(find.text('190 bag XP'), findsOneWidget);
    await _tap(tester, find.byTooltip('View mission'));
    expect(destination, 2);
    expect(store.focusedMissionId, id);
    await store.switchUser('sara');
    await tester.pumpAndSettle();
    expect(find.text('Rooftop terrace'), findsNothing);
    expect(find.text('190 bag XP'), findsNothing);
    expect(find.text('0-day streak'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
