import 'package:clean_and_cool/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Heat gate, unique custody, owner ledger and restart', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Store();
    await s.load();
    await expectLater(s.claim('r1'), throwsStateError);
    await s.setHot(false);
    await s.claim('r1');
    await expectLater(s.claim('r1'), throwsStateError);
    const tag = 'CC-000184';
    await s.issue('r1', tag);
    await expectLater(s.issue('r1', tag), throwsStateError);
    await s.done('r1', 'demo-proof');
    await s.verifySite('r1');
    for (var i = 0; i < 3; i++) {
      await s.advance(tag);
    }
    Future<void> weigh() => s.weigh(tag,
        pet: 2500, aluminium: 500, cardboard: 2000, rejected: 1000);
    await weigh();
    await expectLater(weigh(), throwsStateError);
    expect(s.xp, 190);
    final other = Store();
    await other.load();
    expect(other.xp, 190);
    await other.switchUser('sara');
    expect(other.xp, 0);
  });
}
