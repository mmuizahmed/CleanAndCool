import 'dart:convert';
import 'dart:typed_data';

import 'package:clean_and_cool/core/evidence.dart';
import 'package:clean_and_cool/core/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('only a valid small re-encoded JPEG survives, including a square crop',
      () async {
    final source = img.Image(width: 1024, height: 512);
    source.exif.imageIfd.make = 'Private device';
    final encoded = prepareEvidence(img.encodeJpg(source));
    final bytes = base64Decode(encoded);
    final frame = img.decodeJpg(bytes)!;
    expect(frame.width, 800);
    expect(frame.exif.imageIfd.make, isNull);
    expect(bytes.length, lessThanOrEqualTo(150000));
    final cropped = img.decodeJpg(base64Decode(await cropEvidence(encoded)))!;
    expect(cropped.width, cropped.height);
    expect(() => prepareEvidence(Uint8List(0)), throwsStateError);
    expect(() => prepareEvidence(img.encodePng(source)), throwsStateError);
  });

  test(
      'team streak uses verification day in Karachi, counts once, expires and persists',
      () async {
    var time = DateTime.utc(2026, 12, 12, 18, 59);
    final s = Store(now: () => time);
    await s.load();
    await s.setHot(false);
    await s.claim('r1');
    await s.switchUser('sara');
    await s.join('r1');
    await s.switchUser('muiz');
    await s.done('r1', 'after');
    expect(s.streak, 0);
    await s.verifySite('r1');
    expect(s.streak, 1);
    Future<void> complete() async {
      final id = await s.report(
          title: 'Hall',
          lat: 24.943,
          lng: 67.045,
          photo: 'staged',
          note: '',
          ai: '');
      await s.review(id, true);
      await s.claim(id);
      await s.done(id, 'after');
      await s.verifySite(id);
    }

    await complete();
    expect(s.streak, 1);
    time = time.add(const Duration(minutes: 1));
    await complete();
    expect(s.streak, 2);
    final saved = Store(now: () => time);
    await saved.load();
    expect(saved.streak, 2);
    expect(saved.xp, 0);
    await saved.switchUser('sara');
    expect(saved.streak, 1);
    time = time.add(const Duration(days: 1));
    expect(saved.streak, 0);
    expect(saved.snapshot().keys,
        unorderedEquals(['userId', 'hot', 'reports', 'bags']));
  });

  test('preserve device-only safety stops across switch, restore and restart',
      () async {
    final s = Store();
    await s.load();
    await s.setHot(false);
    await s.claim('r1');
    await s.stopWork('r1');
    await s.restore(s.snapshot());
    final next = Store();
    await next.load();
    expect(next.isStopped('r1'), isTrue);
    await expectLater(next.done('r1', 'after'), throwsStateError);
    await next.switchUser('sara');
    await expectLater(next.join('r1'), throwsStateError);
    await next.reset();
    expect(next.isStopped('r1'), isFalse);
  });

  test('second adult can recheck once when cool, no XP or extra streak',
      () async {
    final s = Store();
    await s.load();
    await s.setHot(false);
    await s.claim('r1');
    await s.done('r1', 'after');
    final date = s.reports.first['createdAt'];
    Future<void> attempt({String? created, int? count = 5}) =>
        s.saveRecheck('r1', 'returned', count,
            createdAt: created ?? date, reviewer: s.userId);
    await expectLater(attempt(), throwsStateError);
    await s.verifySite('r1');
    await expectLater(attempt(), throwsStateError);
    await s.switchUser('sara');
    await expectLater(attempt(created: 'old'), throwsStateError);
    await expectLater(attempt(count: -1), throwsStateError);
    await s.setHot(true);
    await expectLater(attempt(), throwsStateError);
    await s.setHot(false);
    await attempt();
    await expectLater(attempt(), throwsStateError);
    final saved = Store();
    await saved.load();
    expect(saved.recheck('r1')!.outcome, 'returned');
    expect(saved.recheck('r1')!.litterCount, 5);
    expect(saved.recheck('r1')!.checkedAt, s.recheck('r1')!.checkedAt);
    expect(saved.xp, 0);
    expect(saved.streak, 0);
    await saved.reset();
    expect(saved.recheck('r1'), isNull);
  });
}
