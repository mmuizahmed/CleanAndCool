import 'dart:async';
import 'dart:convert';

import 'package:clean_and_cool/core/evidence.dart';
import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/core/theme.dart';
import 'package:clean_and_cool/features/report/report_location.dart';
import 'package:clean_and_cool/features/report/report_page.dart';
import 'package:clean_and_cool/features/report/suggestions.dart';
import 'package:clean_and_cool/main.dart' show CleanAndCoolApp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _jpeg = base64Encode(img.encodeJpg(img.Image(width: 20, height: 12)));

class _RetryStore extends Store {
  int attempts = 0;
  final pending = Completer<void>();

  @override
  Future<String> report({
    required String title,
    required double lat,
    required double lng,
    required String photo,
    required String note,
    required String ai,
  }) async {
    if (++attempts == 1) throw StateError('Test storage unavailable.');
    await pending.future;
    return super.report(
      title: title,
      lat: lat,
      lng: lng,
      photo: photo,
      note: note,
      ai: ai,
    );
  }
}

Future<void> _mount(
  WidgetTester tester,
  Store store, {
  Future<String?> Function(ImageSource)? pick,
  Future<Pin> Function()? locate,
  Suggestions? suggestions,
  ValueChanged<int>? go,
  double scale = 1,
  Size size = const Size(360, 740),
}) async {
  SharedPreferences.setMockInitialValues({});
  await store.load();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: ReportPage(
            store: store,
            pick: pick ?? (_) async => _jpeg,
            locate: locate ?? () async => samplePin,
            crop: (photo) async =>
                prepareEvidence(base64Decode(photo), crop: true),
            suggestions:
                suggestions ?? const Suggestions(apiBase: '', token: ''),
            go: go ?? (_) {},
          ),
        ),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final item = find.text(label);
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, int index, String value) async {
  final field = find.byType(TextField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'report picker has no park placeholder and After opens the lead mission',
      (tester) async {
    final store = Store(parkDemo: true);
    final tabs = <int>[];
    final sources = <ImageSource>[];
    await _mount(
      tester,
      store,
      go: tabs.add,
      pick: (source) async {
        sources.add(source);
        return null;
      },
    );
    expect(find.text('SaafCircle'), findsOneWidget);
    expect(find.text('Demo preview'), findsNothing);
    expect(
        find.image(const AssetImage('lib/core/art/garden.png')), findsNothing);
    expect(sources, isEmpty);
    await tester.tap(find.byTooltip('Quick tips'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Got it');
    await _tap(tester, 'Before');
    expect(sources, [ImageSource.camera]);
    await _tap(tester, 'Frere Hall, Karachi');
    final map = tester.widget<SamplePinMap>(find.byType(SamplePinMap));
    expect(map.center, parkPin);
    expect(map.pin, parkPin);
    await _tap(tester, 'Confirm this pin');
    await _enter(tester, 2, 'Park');
    await _tap(tester, 'Submit report');
    expect(store.reports, hasLength(2));
    expect(find.text('Add a photo to submit.'), findsOneWidget);
    expect(tabs, isEmpty);
    await store.setHot(false);
    await store.claim('r2');
    await _tap(tester, 'After');
    expect(tabs, [2]);
    expect(store.focusedMissionId, 'r2');
  });

  testWidgets(
    'Android center tab opens the camera once per tap and can retry after cancel',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = Store(parkDemo: true);
      await store.load();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final sources = <ImageSource>[];
      final firstCapture = Completer<String?>();
      await tester.pumpWidget(CleanAndCoolApp(
        store: store,
        pick: (source) async {
          sources.add(source);
          if (source == ImageSource.gallery) return null;
          if (!firstCapture.isCompleted) return firstCapture.future;
          return _jpeg;
        },
      ));
      await tester.pumpAndSettle();
      expect(sources, isEmpty);
      for (final tab in [2, 3, 4, 0]) {
        await tester.tap(find.byKey(ValueKey('tab-$tab')));
        await tester.pumpAndSettle();
      }
      expect(sources, isEmpty);

      final camera = find.byKey(const ValueKey('tab-1'));
      await tester.tap(camera);
      await tester.pump();
      expect(sources, [ImageSource.camera]);
      await tester.tap(camera);
      await tester.pump();
      expect(sources, [ImageSource.camera]);

      firstCapture.complete(null);
      await tester.pumpAndSettle();
      await store.setHot(false);
      await tester.pumpAndSettle();
      expect(sources, [ImageSource.camera]);
      expect(find.text('Retake'), findsNothing);
      await _tap(tester, 'Gallery');
      expect(sources, [ImageSource.camera, ImageSource.gallery]);

      await tester.tap(camera);
      await tester.pumpAndSettle();
      expect(find.text('Retake'), findsOneWidget);
      await store.setHot(true);
      await tester.pumpAndSettle();
      expect(sources,
          [ImageSource.camera, ImageSource.gallery, ImageSource.camera]);
      expect(find.text('Retake'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('cancel, denied camera and oversized retake keep the draft', (
    tester,
  ) async {
    final store = Store();
    var calls = 0;
    await _mount(
      tester,
      store,
      pick: (source) async {
        calls++;
        if (calls == 1) return null;
        if (source == ImageSource.camera) throw StateError('Camera denied.');
        if (calls == 4) throw StateError('Choose a smaller JPEG.');
        return _jpeg;
      },
    );
    await _enter(tester, 2, 'Gate A');
    await _tap(tester, 'Camera');
    expect(find.text('Retake'), findsNothing);
    await _tap(tester, 'Camera');
    expect(find.text('Camera denied.'), findsOneWidget);
    await _tap(tester, 'Gallery');
    expect(find.text('Retake'), findsOneWidget);
    await _tap(tester, 'Gallery');
    expect(find.text('Choose a smaller JPEG.'), findsOneWidget);
    expect(find.text('Retake'), findsOneWidget);
    expect(find.text('Gate A'), findsOneWidget);
    await _tap(tester, 'Remove');
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gate A'), findsOneWidget);
    expect(store.reports, hasLength(1));
  });

  testWidgets(
    'denied GPS, sample map, validation and save at 360px with large text',
    (tester) async {
      final store = Store();
      var requests = 0;
      final tabs = <int>[];
      await _mount(
        tester,
        store,
        scale: 1.5,
        go: tabs.add,
        locate: () async {
          requests++;
          throw StateError('GPS access denied.');
        },
      );
      expect(requests, 0);
      await _tap(tester, 'Submit report');
      expect(find.text('Add a photo to submit.'), findsOneWidget);
      await _tap(tester, 'Gallery');
      expect(find.text('AI unavailable · review manually'), findsOneWidget);
      await _tap(tester, 'Use GPS');
      expect(requests, 1);
      expect(find.text('GPS access denied.'), findsOneWidget);
      expect(find.text('Retake'), findsOneWidget);
      await _tap(tester, 'Confirm this pin');
      await _enter(tester, 0, 'NaN');
      await _enter(tester, 1, '-181');
      await _enter(tester, 2, '  ');
      await _tap(tester, 'Submit report');
      expect(find.text('Enter a landmark.'), findsOneWidget);
      expect(find.text('Choose and confirm a valid location.'), findsOneWidget);
      expect(store.reports, hasLength(1));
      final map = find.byType(SamplePinMap);
      await tester.ensureVisible(map);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getTopLeft(map) + const Offset(60, 70));
      await tester.pumpAndSettle();
      expect(find.text('Sample map pin'), findsOneWidget);
      await _enter(tester, 2, '  East gate  ');
      await _enter(tester, 3, 'Dry props');
      await _tap(tester, 'Submit report');
      expect(tabs, isEmpty);
      await _tap(tester, 'Confirm this pin');
      await _tap(tester, 'Submit report');
      expect(tabs, [2]);
      expect(find.text('Saved · waiting for review'), findsOneWidget);
      expect(find.text('Retake'), findsNothing);
      expect(find.text('Dry props'), findsNothing);
      expect(store.reports, hasLength(2));
      final row = store.reports.first;
      expect(row['title'], 'East gate');
      expect(row['lng'], lessThan(samplePin.lng));
      expect(row['note'], 'Dry props');
      expect(row['photo'], _jpeg);
      expect(row['ai'], '');
      expect(row['status'], 'pending');
      expect(store.focusedMissionId, row['id']);
      final reopened = Store();
      await reopened.load();
      expect(reopened.reports.first, row);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GPS requires confirmation, retry preserves fields and double taps save once',
    (tester) async {
      final retry = _RetryStore();
      await _mount(tester, retry, locate: () async => (lat: 24.91, lng: 67.03));
      await _tap(tester, 'Gallery');
      await _tap(tester, 'Confirm this pin');
      await _tap(tester, 'Use GPS');
      await _enter(tester, 2, 'Court');
      await _tap(tester, 'Submit report');
      expect(retry.attempts, 0);
      await _tap(tester, 'Confirm this pin');
      await _tap(tester, 'Submit report');
      expect(find.text('Test storage unavailable.'), findsOneWidget);
      expect(find.text('Court'), findsOneWidget);
      expect(find.text('Retake'), findsOneWidget);
      final submit = find.text('Submit report');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(retry.attempts, 2);
      retry.pending.complete();
      await tester.pumpAndSettle();
      expect(retry.reports, hasLength(2));
      expect(retry.reports.first['lat'], 24.91);
      expect(retry.reports.first['lng'], 67.03);
    },
  );

  testWidgets(
    'analysis timeout allows a manual report with keyboard open at 390px',
    (tester) async {
      final store = Store();
      final pending = Completer<http.Response>();
      await _mount(
        tester,
        store,
        size: const Size(390, 844),
        suggestions: Suggestions(
          apiBase: 'http://localhost:8787',
          token: 'test',
          client: MockClient((_) => pending.future),
        ),
      );
      await _tap(tester, 'Camera');
      await _tap(tester, 'Analyze recyclables');
      await _tap(tester, 'Send crop');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('AI unavailable · review manually'), findsOneWidget);
      await _tap(tester, 'Confirm this pin');
      final landmark = 'Main hall, ${'east ' * 30}courtyard';
      await _enter(tester, 2, landmark);
      tester.view.viewInsets =
          FakeViewPadding(bottom: 320 * tester.view.devicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await _tap(tester, 'Submit report');
      expect(store.reports.first['title'], landmark);
      expect(store.reports.first['ai'], '');
      expect(store.reports.first['status'], 'pending');
      pending.complete(http.Response('{"suggestion":"PET"}', 200));
      await tester.pumpAndSettle();
      expect(store.reports.first['ai'], '');
    },
  );

  testWidgets(
    'explicit crop consent, network failure, retry and fresh photo reset',
    (tester) async {
      final store = Store();
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return requests.length == 1
            ? http.Response('Unavailable', 503)
            : http.Response('{"suggestion":"PET, cardboard"}', 200);
      });
      await _mount(
        tester,
        store,
        suggestions: Suggestions(
          apiBase: 'http://127.0.0.1:8787',
          token: 'test',
          client: client,
        ),
      );
      await _tap(tester, 'Gallery');
      await _tap(tester, 'Analyze recyclables');
      await _tap(tester, 'Cancel');
      expect(requests, isEmpty);
      await _tap(tester, 'Analyze recyclables');
      await _tap(tester, 'Send crop');
      expect(find.text('AI unavailable · review manually'), findsOneWidget);
      final request = requests.single;
      expect(request.url.path, '/api/analyze');
      expect(request.method, 'POST');
      expect(request.headers['Authorization'], 'Bearer test');
      final payload = jsonDecode(request.body) as Map;
      expect(payload.keys, ['photo']);
      final jpeg = img.decodeJpg(base64Decode(payload['photo']));
      expect(jpeg!.height, jpeg.width);
      await _tap(tester, 'Analyze recyclables');
      await _tap(tester, 'Send crop');
      expect(find.textContaining('PET, cardboard'), findsOneWidget);
      await _tap(tester, 'Retake');
      expect(find.textContaining('PET, cardboard'), findsNothing);
    },
  );

  test(
      'analysis skips unsafe endpoints and ignores malformed responses and timeouts',
      () async {
    const remote = Suggestions(apiBase: 'http://example.org', token: 'test');
    expect(remote.available, isFalse);
    for (final body in ['{}', 'not JSON', '{"suggestion":"safe"}', null]) {
      final client = MockClient((_) async {
        if (body == null) return Completer<http.Response>().future;
        return http.Response(body, 200);
      });
      final suggestions = Suggestions(
        apiBase: 'https://example.org',
        token: 'test',
        client: client,
        timeout: const Duration(milliseconds: 20),
      );
      expect(await suggestions.analyze(_jpeg), isNull);
    }
  });
}
