import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/core/theme.dart';
import 'package:clean_and_cool/features/rewards/rewards_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _code = 'CC-000184';

Future<Store> _started() async {
  final store = Store();
  await store.load();
  await store.setHot(false);
  await store.claim('r1');
  return store;
}

Future<void> _open(
  WidgetTester tester,
  Store store, {
  ValueChanged<int>? go,
  double scale = 1,
  Size viewport = const Size(360, 740),
  double keyboard = 0,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: MediaQuery(
        data: MediaQueryData.fromView(tester.view).copyWith(
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard)),
        child: Scaffold(
          appBar: AppBar(title: const Text('Clean & Cool')),
          bottomNavigationBar: const SizedBox(height: 80),
          body: AnimatedBuilder(
            animation: store,
            builder: (context, _) => RewardsPage(
              key: ValueKey(store),
              store: store,
              go: go ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(
  WidgetTester tester,
  String label, {
  bool twice = false,
}) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  final position = tester.getCenter(target);
  await tester.tap(target);
  // A second touch can land after the confirmation sheet has started closing.
  if (twice) await tester.tapAt(position);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, Finder field, String value) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> _lookup(WidgetTester tester) async {
  await _tap(tester, 'Demo board');
  await _enter(tester, find.byType(TextField), ' cc-000184 ');
  await _tap(tester, 'Find bag');
}

Future<void> _grams(
  WidgetTester tester,
  String pet,
  String aluminium,
  String cardboard,
  String rejected,
) async {
  final values = {
    'pet': pet,
    'aluminium': aluminium,
    'cardboard': cardboard,
    'rejected': rejected,
  };
  for (final item in values.entries) {
    await _enter(tester, find.byKey(ValueKey(item.key)), item.value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Empty state links to Missions, hot and stopped sites block issue',
    (tester) async {
      final store = Store();
      await store.load();
      var destination = -1;
      await _open(tester, store, go: (tab) => destination = tab, scale: 1.35);
      expect(find.text('Profile'), findsOneWidget);
      await _tap(tester, 'Go to Missions');
      expect(destination, 2);

      await store.setHot(false);
      await store.claim('r1');
      await store.setHot(true);
      await tester.pumpAndSettle();
      expect(find.textContaining('Heat warning'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Assign bag'),
            )
            .onPressed,
        isNull,
      );
      await store.setHot(false);
      await store.stopWork('r1');
      await tester.pumpAndSettle();
      expect(find.textContaining('Work stopped'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Assign bag'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A tag belongs to one person and the QR view labels the normalized code',
    (tester) async {
      final store = await _started();
      await _open(tester, store);
      await _enter(tester, find.byType(TextField), 'X');
      await _tap(tester, 'Assign bag');
      expect(find.textContaining('six digits'), findsOneWidget);
      expect(store.bags, isEmpty);

      await _enter(tester, find.byType(TextField), ' cc-000184 ');
      await _tap(tester, 'Assign bag', twice: true);
      expect(store.bags.single['code'], _code);
      expect(store.bags.single['owner'], 'muiz');
      await tester.tap(find.byTooltip('Show QR code'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<QrImageView>(find.byType(QrImageView)).semanticsLabel,
        'Bag code $_code',
      );
      await _tap(tester, 'Close');

      await store.switchUser('sara');
      await store.join('r1');
      await tester.pumpAndSettle();
      expect(find.text('Bag tracking'), findsNothing);
      await _enter(tester, find.byType(TextField), _code);
      await _tap(tester, 'Assign bag');
      expect(find.textContaining('already issued'), findsOneWidget);
      await _enter(tester, find.byType(TextField), 'CC-000185');
      await _tap(tester, 'Assign bag');
      expect(store.bags.last['owner'], 'sara');
      expect(find.text('CC-000185'), findsOneWidget);
      await _lookup(tester);
      expect(find.text('Owner · Muiz'), findsOneWidget);
      expect(store.xp, 0);
    },
  );

  testWidgets(
    'Missions opens the selected mission even with previous bags and keyboard open',
    (tester) async {
      final store = await _started();
      final other = await store.report(
        title: 'Hall entrance by the side street opposite the main courtyard',
        lat: 24.95,
        lng: 67.05,
        photo: 'staged',
        note: '',
        ai: '',
      );
      await store.review(other, true);
      await store.claim(other);
      await store.issue(other, 'CC-000185');
      final third = await store.report(
        title: 'East lobby',
        lat: 24.95,
        lng: 67.05,
        photo: 'prop',
        note: '',
        ai: '',
      );
      await store.review(third, true);
      await store.claim(third);
      await store.issue(third, _code);
      store.focusMission('r1');
      var destination = -1;
      await _open(tester, store,
          viewport: const Size(390, 844),
          keyboard: 290,
          scale: 1.35,
          go: (index) => destination = index);
      await _enter(tester, find.byType(TextField), 'CC-000186');
      await _tap(tester, 'Assign bag');
      expect(store.bags.last['reportId'], 'r1');
      expect(store.bags.length, 3);
      expect(find.text('CC-000186'), findsOneWidget);
      await _tap(tester, 'Back to Missions');
      expect(destination, 2);
      expect(store.focusedMissionId, 'r1');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Each handoff requires a tap, weights require confirmation, receipt survives reload',
    (tester) async {
      final store = await _started();
      await store.issue('r1', _code);
      await store.done('r1', 'example proof');
      await store.verifySite('r1');
      await _open(tester, store);
      expect(find.textContaining('XP pending'), findsOneWidget);
      await _tap(tester, 'Demo board');
      await _enter(tester, find.byType(TextField), 'CC-000999');
      await _tap(tester, 'Find bag');
      expect(find.textContaining('Unknown bag code'), findsOneWidget);
      await _enter(tester, find.byType(TextField), _code);
      await _tap(tester, 'Find bag');
      await _tap(tester, 'Confirm handover', twice: true);
      expect(store.bags.single['status'], 'handed');
      await _tap(tester, 'Start transit');
      expect(store.bags.single['status'], 'transit');
      expect(find.byKey(const ValueKey('pet')), findsNothing);
      await _tap(tester, 'Confirm receipt');
      expect(store.xp, 0);

      await _grams(tester, '-1', '0', '0', '0');
      await _tap(tester, 'Review weights');
      expect(find.textContaining('Use whole grams'), findsOneWidget);
      await _enter(tester, find.byKey(const ValueKey('pet')), '0');
      await _tap(tester, 'Review weights');
      expect(find.text('Enter a positive total weight.'), findsOneWidget);
      await _grams(tester, '2500', '500', '2000', '1000');
      expect(find.text('5 kg accepted · 190 XP possible'), findsOneWidget);
      await _tap(tester, 'Review weights');
      expect(store.xp, 0);
      await _tap(tester, 'Edit weights');
      expect(store.xp, 0);
      await _tap(tester, 'Review weights');
      await _tap(tester, 'Verify · 190 XP', twice: true);
      expect(store.xp, 190);
      expect(find.text('+190 XP'), findsOneWidget);
      expect(find.text('5 kg accepted · 190 XP'), findsOneWidget);
      expect(find.text('1 kg rejected'), findsOneWidget);
      for (final award in ['100 XP', '50 XP', '40 XP']) {
        expect(find.text(award), findsOneWidget);
      }
      await _tap(tester, 'My bag');
      expect(find.text('Demo prize · 190/250 XP'), findsOneWidget);
      await _lookup(tester);
      expect(find.text('Review weights'), findsNothing);
      expect(find.text('+190 XP'), findsOneWidget);

      final restarted = Store();
      await restarted.load();
      await _open(tester, restarted, scale: 1.35);
      expect(find.text('+190 XP'), findsOneWidget);
      await restarted.switchUser('sara');
      await tester.pumpAndSettle();
      expect(restarted.xp, 0);
      expect(find.text('+190 XP'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Rejected-only bag is valid and pays zero, even with larger type',
    (tester) async {
      final store = await _started();
      await store.issue('r1', _code);
      for (var i = 0; i < 3; i++) {
        await store.advance(_code);
      }
      await _open(tester, store, scale: 1.35);
      await _lookup(tester);
      await _grams(tester, '0', '0', '0', '10');
      await _tap(tester, 'Review weights');
      await _tap(tester, 'Verify · 0 XP');
      expect(store.bags.single['status'], 'weighed');
      expect(store.xp, 0);
      expect(find.text('0.01 kg rejected'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Early and repeated weigh fail, each material is floored independently',
    () async {
      final store = await _started();
      await store.issue('r1', _code);
      Future<void> weigh() => store.weigh(
            _code,
            pet: 49,
            aluminium: 19,
            cardboard: 99,
            rejected: 900,
          );
      await expectLater(weigh(), throwsStateError);
      for (var i = 0; i < 3; i++) {
        await store.advance(_code);
      }
      await weigh();
      expect(store.xp, 3);
      await expectLater(weigh(), throwsStateError);
      expect(store.xp, 3);
    },
  );
}
