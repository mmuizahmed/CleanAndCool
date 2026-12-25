import 'dart:async';
import 'dart:convert';

import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/core/theme.dart';
import 'package:clean_and_cool/features/missions/missions_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Store store;
  late List<int> tabs;
  final photo = base64Encode(img.encodeJpg(img.Image(width: 8, height: 4)));

  void scenario(String name, WidgetTesterCallback body) {
    testWidgets(name, (tester) async {
      SharedPreferences.setMockInitialValues({});
      store = Store();
      await store.load();
      tabs = [];
      await body(tester);
    });
  }

  Future<String> report() => store.report(
        title: 'A very long landmark at the entrance to the main hall',
        lat: 24.943,
        lng: 67.045,
        photo: photo,
        note: 'By the steps',
        ai: 'PET',
      );

  Future<void> show(
    WidgetTester tester, {
    Future<String?> Function(ImageSource)? pick,
    VoidCallback? openCircle,
    double scale = 1,
    Size size = const Size(360, 740),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: MissionsPage(
            store: store,
            go: tabs.add,
            pickPhoto: pick ?? (_) async => photo,
            openCircle: openCircle,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(
    WidgetTester tester,
    String text, {
    bool twice = false,
  }) async {
    final control = find.text(text).last;
    await tester.ensureVisible(control);
    await tester.pumpAndSettle();
    await tester.tap(control);
    if (twice) await tester.tap(control);
    await tester.pumpAndSettle();
  }

  Future<void> checks(WidgetTester tester) async {
    await tap(tester, 'Only clean, dry demo recyclables');
    await tap(tester, 'East desk is open and has room');
  }

  scenario(
    'Heat blocks work, safety checks gate claims, stops also block bags',
    (tester) async {
      await show(tester, scale: 1.4);
      expect(find.text('Claim mission'), findsNothing);
      await tap(tester, 'Demo heat alert');
      expect(tabs, [0]);
      await expectLater(store.claim('r1'), throwsStateError);
      await store.setHot(false);
      await tester.pumpAndSettle();
      await tap(tester, 'Claim mission');
      expect(store.reports.first['status'], 'open');
      await checks(tester);
      await tap(tester, 'Claim mission', twice: true);
      expect(store.reports.first['members'], ['muiz']);
      await expectLater(store.claim('r1'), throwsStateError);
      await tap(tester, 'Stop work');
      await tap(tester, 'Pause all work for heat');
      expect(store.hot, isTrue);
      expect(find.text('Get my bag'), findsNothing);
      await store.setHot(false);
      await tester.pumpAndSettle();
      await tap(tester, 'Stop work');
      await tap(tester, 'Stop at this site');
      expect(store.hot, isFalse);
      expect(store.isStopped('r1'), isTrue);
      expect(find.text('Mark done'), findsNothing);
      await expectLater(store.issue('r1', 'CC-000184'), throwsStateError);
      expect(tester.takeException(), isNull);
    },
  );

  scenario('Reviewer must check conditions, can refer without approving', (
    tester,
  ) async {
    final id = await report();
    await store.setHot(false);
    await show(tester);
    await tap(tester, 'Demo reviewer');
    expect(find.text('By the steps'), findsOneWidget);
    expect(find.textContaining('24.94300, 67.04500'), findsOneWidget);
    await tap(tester, 'Approve mission');
    expect(store.reports.first['status'], 'pending');
    await tap(tester, 'Refer for professional review');
    expect(store.reports.first['status'], 'referred');
    expect(find.text('Claim mission'), findsNothing);
    await expectLater(store.claim(id), throwsStateError);
    store.focusMission('r1');
    await tester.pumpAndSettle();
    expect(find.text('Claim mission'), findsOneWidget);
    expect(find.text('Demo reviewer'), findsNothing);
  });

  scenario(
    'Manual review through joined team and proof, no XP for site verification',
    (tester) async {
      final id = await report();
      await store.setHot(false);
      await show(tester);
      await tap(tester, 'Demo reviewer');
      await checks(tester);
      await tap(tester, 'Approve mission');
      await checks(tester);
      await tap(tester, 'Claim mission');
      await tap(tester, 'Get my bag');
      expect(tabs, [3]);
      expect(store.focusedMissionId, id);
      await store.issue(id, 'CC-000184');
      await store.switchUser('sara');
      await tester.pumpAndSettle();
      expect(find.text('Claim mission'), findsNothing);
      await checks(tester);
      await tap(tester, 'Join team', twice: true);
      expect(store.reports.first['members'], ['muiz', 'sara']);
      expect(find.text('Mark done'), findsNothing);
      await expectLater(store.done(id, photo), throwsStateError);
      await store.switchUser('muiz');
      await tester.pumpAndSettle();
      await tap(tester, 'Mark done');
      expect(store.reports.first['status'], 'claimed');
      await expectLater(store.done(id, ''), throwsStateError);
      await tap(tester, 'Gallery');
      expect(find.text('Cleanup proof'), findsOneWidget);
      expect(find.text('Before'), findsOneWidget);
      expect(find.text('After'), findsOneWidget);
      await tap(tester, 'Mark done', twice: true);
      expect(find.text('Done · awaiting review'), findsOneWidget);
      expect(store.reports.first['after'], photo);
      await tap(tester, 'Demo reviewer');
      expect(find.text('Before'), findsOneWidget);
      expect(find.text('After'), findsOneWidget);
      await tap(tester, 'Verify site');
      expect(find.text('Site verified'), findsOneWidget);
      expect(find.text('Mission complete!'), findsOneWidget);
      expect(find.text('XP pending'), findsOneWidget);
      expect(find.text('0 XP total'), findsOneWidget);
      expect(store.xp, 0);
      expect(store.bags.single['status'], 'issued');
      expect(find.text('2 volunteers · 0 of 1 weighed'), findsOneWidget);
      expect(find.text('Weighing pending'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await store.advance('CC-000184');
      }
      await store.weigh(
        'CC-000184',
        pet: 2500,
        aluminium: 500,
        cardboard: 2000,
        rejected: 1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('5 kg accepted'), findsOneWidget);
      expect(find.text('+190 XP'), findsOneWidget);
      expect(find.text('Weighing pending'), findsNothing);
      await store.switchUser('sara');
      await tester.pumpAndSettle();
      expect(find.text('5 kg accepted'), findsOneWidget);
      expect(store.xp, 0);
      expect(find.text('View my bag'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  scenario('Denied camera and cancellation preserve the after photo', (
    tester,
  ) async {
    await store.setHot(false);
    await store.claim('r1');
    var picked = false;
    await show(
      tester,
      pick: (source) async {
        if (source == ImageSource.camera) throw StateError('Camera denied');
        if (picked) return null;
        picked = true;
        return photo;
      },
    );
    await tap(tester, 'Camera');
    expect(find.text('Camera denied'), findsOneWidget);
    await tap(tester, 'Gallery');
    await tap(tester, 'Gallery');
    await tap(tester, 'Mark done');
    expect(store.reports.first['after'], photo);
    expect(store.xp, 0);
  });

  scenario('Changing alert while picking invalidates the field action', (
    tester,
  ) async {
    final result = Completer<String?>();
    await store.setHot(false);
    await store.claim('r1');
    await show(tester, pick: (_) => result.future);
    await tester.ensureVisible(find.text('Gallery'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pump();
    await store.setHot(true);
    result.complete(photo);
    await tester.pumpAndSettle();
    expect(find.text('Mark done'), findsNothing);
    expect(store.reports.first['after'], isEmpty);
    expect(tester.takeException(), isNull);
  });

  scenario('Review sheet reacts to stale status', (tester) async {
    final id = await report();
    await show(tester);
    await tap(tester, 'Demo reviewer');
    await store.review(id, false);
    await tester.pumpAndSettle();
    expect(find.text('Approve mission'), findsNothing);
    expect(find.textContaining('Mission changed'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Referred'), findsOneWidget);
  });

  scenario('Empty state goes to Report', (tester) async {
    await store.restore({
      'userId': 'muiz',
      'hot': false,
      'reports': [],
      'bags': [],
    });
    await show(tester);
    await tap(tester, 'Report a site');
    expect(tabs, [1]);
  });

  scenario('Nonmembers cannot see the private after photo or team result',
      (tester) async {
    await store.setHot(false);
    await store.claim('r1');
    await store.done('r1', photo);
    await store.verifySite('r1');
    await show(tester, size: const Size(390, 844), scale: 1.5);
    expect(find.text('1 volunteer · No bags assigned'), findsOneWidget);
    await tester.tap(find.byTooltip('Mission details'));
    await tester.pumpAndSettle();
    expect(find.text('After'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await store.switchUser('sara');
    await tester.pumpAndSettle();
    expect(find.text('Team result'), findsNothing);
    expect(find.text('Mission complete!'), findsNothing);
    expect(find.text('Site recheck'), findsOneWidget);
    await tester.tap(find.byTooltip('Mission details'));
    await tester.pumpAndSettle();
    expect(find.text('After'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  scenario('Park artwork is illustrative and does not become evidence',
      (tester) async {
    store = Store(parkDemo: true);
    await store.reset();
    await store.setHot(false);
    var openedCircle = false;
    await show(tester, openCircle: () => openedCircle = true);
    expect(find.text('Frere Hall Garden'), findsOneWidget);
    expect(find.text('Water 80 m'), findsOneWidget);
    expect(find.text('Shade 30 m'), findsOneWidget);
    await tap(tester, 'Claim mission');
    expect(store.reports.first['status'], 'open');
    await checks(tester);
    await tap(tester, 'Claim mission');
    await tap(tester, 'Gallery');
    expect(find.text('Demo site · no before photo'), findsOneWidget);
    expect(find.text('Before'), findsNothing);
    await tap(tester, 'Mark done');
    await tap(tester, 'Demo reviewer');
    await tap(tester, 'Verify site');
    expect(find.text('No bag assigned'), findsOneWidget);
    expect(find.text('1 day in a row'), findsOneWidget);
    await tap(tester, 'Open Circle');
    expect(openedCircle, isTrue);
    await tap(tester, 'Back to map');
    expect(tabs, [0]);
    expect(store.xp, 0);
  });
}
