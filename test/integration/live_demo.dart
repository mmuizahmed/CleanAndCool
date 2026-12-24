// Run explicitly against a new, disposable loopback database. The two phases
// use fresh app processes and are separated by a service restart.
import 'package:clean_and_cool/core/demo_sync.dart';
import 'package:clean_and_cool/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('loopback Flutter → Node → MongoDB receipt', () async {
    const phase = String.fromEnvironment('REHEARSAL_PHASE');
    final sync = DemoSync();
    addTearDown(sync.close);
    expect(sync.configured, isTrue);
    expect(Uri.parse(sync.base).host, '127.0.0.1');
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    if (phase == 'save') {
      await store.setHot(false);
      await store.claim('r1');
      const tag = 'CC-000184';
      await store.issue('r1', tag);
      for (var i = 0; i < 3; i++) {
        await store.advance(tag);
      }
      await store.weigh(tag,
          pet: 2500, aluminium: 500, cardboard: 2000, rejected: 1000);
      // The fresh preferences force version 0. An existing database cannot be overwritten.
      expect(await sync.save(store), 1);
    } else {
      expect(phase, 'restore');
      await expectLater(sync.save(store), throwsA(isA<Conflict>()));
      await store.switchUser('sara');
      final copy = await sync.read();
      expect(copy.version, 1);
      await sync.restore(store, copy, store.revision);
      expect(store.userId, 'sara');
      expect(store.xp, 0);
      await store.switchUser('muiz');
      expect(store.xp, 190);
      expect(store.reports.single['title'], 'Café courtyard');
      expect(store.bags.single['rejected'], 1000);
    }
  });
}
