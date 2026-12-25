import 'package:clean_and_cool/core/store.dart';
import 'package:clean_and_cool/features/explore/explore_page.dart';
import 'package:clean_and_cool/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Store store;
  late List<int> tabs;
  Future<void> show(WidgetTester t, {double scale = 1}) async {
    SharedPreferences.setMockInitialValues({});
    store = Store();
    await store.load();
    tabs = [];
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 740);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
        home: Scaffold(
            body: ExplorePage(store: store, go: tabs.add),
            bottomNavigationBar: const SizedBox(height: 74))));
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets(
      'Cooling points work without GPS, warning and cool morning are distinct',
      (t) async {
    await show(t);
    expect(find.text('Heat warning · 39°C'), findsOneWidget);
    for (final p in {'Water': 'East lobby · 60 m', 'Shade': 'Courtyard · 110 m'}
        .entries) {
      await tap(t, find.text(p.key));
      expect(find.text(p.value), findsOneWidget);
      expect(find.textContaining('13:55 PKT'), findsOneWidget);
      await tap(t, find.text('Back to map'));
    }
    await store.setHot(false);
    await t.pumpAndSettle();
    expect(find.textContaining('39°C'), findsNothing);
    await t.tap(find.text('Pause for heat'));
    await t.tap(find.text('Pause for heat'));
    await t.pumpAndSettle();
    expect(store.hot, true);
    expect(t.takeException(), isNull);
  });
  testWidgets('Search includes new data and opens the specific older mission',
      (t) async {
    await show(t);
    await store.report(
        title: 'New hall',
        lat: 25,
        lng: 67,
        photo: 'evidence',
        note: '',
        ai: '');
    await t.pumpAndSettle();
    expect(find.text('Pending review'), findsOneWidget);
    await tap(t, find.byTooltip('Search places'));
    await t.enterText(find.byType(TextField), 'café');
    await t.pumpAndSettle();
    await tap(t, find.text('Café courtyard').last);
    await tap(t, find.text('Open in Missions'));
    expect(store.focusedMissionId, 'r1');
    expect(tabs, [2]);
    await store
        .restore({'hot': true, 'userId': 'muiz', 'reports': [], 'bags': []});
    await t.pumpAndSettle();
    expect(find.text('No missions yet'), findsOneWidget);
    await tap(t, find.text('Report a site'));
    expect(tabs, [2, 1]);
    expect(t.takeException(), isNull);
  });
  testWidgets('enlarged text still exposes amenity details and navigation',
      (t) async {
    await show(t, scale: 1.7);
    await tap(t, find.text('Shade'));
    expect(find.textContaining('Benches are under'), findsOneWidget);
    await tap(t, find.text('Back to map'));
    await tap(t, find.text('Report a site'));
    expect(tabs, [1]);
    expect(t.takeException(), isNull);
  });
}
