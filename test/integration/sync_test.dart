import 'dart:async';
import 'dart:convert';

import 'package:clean_and_cool/core/demo_sync.dart';
import 'package:clean_and_cool/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Store store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = Store();
    await store.load();
  });
  DemoSync adapter(Future<http.Response> Function(http.Request) fn) => DemoSync(
      base: 'http://127.0.0.1:8787',
      token: 'test',
      client: MockClient(fn),
      timeout: const Duration(milliseconds: 100));

  test(
      'version persists and a conflict never advances it or replaces local edits',
      () async {
    final versions = <int>[];
    Future<http.Response> mock(http.Request request) async {
      expect(request.url.path, '/api/demo');
      expect(request.headers['authorization'], 'Bearer test');
      expect(request.method, 'PUT');
      final data = jsonDecode(request.body);
      versions.add(data['version']);
      if (versions.length > 1) return http.Response('{}', 409);
      return http.Response.bytes(
          utf8.encode(jsonEncode({'version': 1, 'state': data['state']})), 200);
    }

    expect(await adapter(mock).save(store), 1);
    await store.setHot(false);
    for (var i = 0; i < 2; i++) {
      await expectLater(adapter(mock).save(store), throwsA(isA<Conflict>()));
    }
    expect(store.hot, isFalse);
    expect(versions, [0, 1, 1]);
  });

  test('read is non-mutating, restore checks revision and keeps active user',
      () async {
    final copy = store.snapshot();
    await store.switchUser('sara');
    await store.setHot(false);
    final sync = adapter((req) async {
      expect(req.method, 'GET');
      return http.Response.bytes(
          utf8.encode(jsonEncode({'state': copy, 'version': 4})), 200);
    });
    final remote = await sync.read();
    expect(store.hot, isFalse);
    final version = store.revision;
    await store.claim('r1');
    await expectLater(sync.restore(store, remote, version), throwsStateError);
    expect(store.reports.single['status'], 'claimed');
    await sync.restore(store, remote, store.revision);
    expect(store.userId, 'sara');
    expect(store.hot, isTrue);
    expect(store.reports.single['status'], 'open');
  });

  test('unconfigured, malformed, empty and timeout leave local data alone',
      () async {
    final initial = store.snapshot();
    expect(DemoSync(base: 'http://example.org', token: 'test').configured,
        isFalse);
    await expectLater(DemoSync(base: '', token: '').read(), throwsStateError);
    await expectLater(
        adapter((_) async => http.Response('{"version":0,"state":null}', 200))
            .read(),
        throwsStateError);
    await expectLater(
        adapter((_) async => http.Response('{"version":2,"state":{}}', 200))
            .read(),
        throwsFormatException);
    await expectLater(
        adapter((_) => Completer<http.Response>().future).save(store),
        throwsA(isA<TimeoutException>()));
    expect(store.snapshot(), initial);
  });

  test('invalid remote awards and duplicate tags are rejected before restore',
      () async {
    await store.setHot(false);
    await store.claim('r1');
    await store.issue('r1', 'CC-000184');
    final copy = store.snapshot();
    copy['bags'][0]['xp'] = 190;
    expect(() => validateBackup(copy), throwsFormatException);
    copy['bags'][0]['xp'] = 0;
    copy['bags'].add(copy['bags'][0]);
    expect(() => validateBackup(copy), throwsFormatException);
    expect(store.xp, 0);
  });
}
