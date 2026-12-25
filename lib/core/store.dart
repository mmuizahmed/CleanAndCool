import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A single-device rehearsal. Role switching is simulated, not authentication.
/// Treat the exposed maps as read-only and await actions to catch StateError.
/// Pass small image references or compressed thumbnails only. No personal data.
class Store extends ChangeNotifier {
  Store({DateTime Function()? now, this.parkDemo = false})
      : _now = now ?? DateTime.now;
  final bool parkDemo;
  final DateTime Function() _now;
  static const _key = 'clean_cool_demo_v1';
  final List<Map<String, dynamic>> reports = [];
  final List<Map<String, dynamic>> bags = [];
  bool _hot = true;
  bool get hot => _hot;
  String _user = 'muiz';
  String get userId => _user;
  Future<void> _writes = Future<void>.value();
  String? _persisted;
  bool _saving = false;
  bool get saving => _saving;
  int _revision = 0;
  int get revision => _revision;

  String? _focused;
  String? get focusedMissionId => _focused;
  void focusMission(String id) {
    if (_focused == id || !reports.any((r) => r['id'] == id)) return;
    _focused = id;
    notifyListeners();
  }

  // Local metadata stays out of the v1 service contract. Include creation
  // time so two distinct rehearsals using the same report id never mix.
  final _stopped = <String>{};
  final _verifiedDays = <String, int>{};
  final _rechecks = <String, dynamic>{};
  String _keyFor(Map<String, dynamic> row) =>
      '${row['id']}@${row['createdAt']}';
  bool isStopped(String id) =>
      reports.any((row) => row['id'] == id && _stopped.contains(_keyFor(row)));

  ({String outcome, int? litterCount, DateTime checkedAt})? recheck(String id) {
    final row = reports
        .where((r) => r['id'] == id && r['status'] == 'verified')
        .firstOrNull;
    if (row == null) return null;
    final saved = _rechecks[_keyFor(row)];
    if (saved == null) return null;
    return (
      outcome: saved['outcome'] as String,
      litterCount: saved['count'] as int?,
      checkedAt: DateTime.parse(saved['at'])
    );
  }

  Future<void> saveRecheck(
    String id,
    String outcome,
    int? count, {
    required String createdAt,
    required String reviewer,
  }) async {
    _field(id);
    final site = _site(id, 'verified');
    _check(site['createdAt'] == createdAt && userId == reviewer,
        'Site or reviewer changed.');
    _check(site['lead'] != userId, 'Ask a different adult to recheck.');
    _check(
        ['clear', 'returned', 'unknown'].contains(outcome) &&
            (count == null || (count >= 0 && count <= 9007199254740991)),
        'Choose a valid result and count.');
    final key = _keyFor(site);
    _check(!_rechecks.containsKey(key), 'This recheck is already recorded.');
    _rechecks[key] = {
      'outcome': outcome,
      'count': count,
      'at': _now().toUtc().toIso8601String()
    };
    await _save();
  }

  Future<void> stopWork(String id) async {
    _ready();
    final row = reports.firstWhere((r) => r['id'] == id,
        orElse: () => throw StateError('Report not found.'));
    _check(['claimed', 'open'].contains(row['status']), 'Mission changed.');
    _stopped.add(_keyFor(row));
    await _save();
  }

  int get today =>
      _now().toUtc().add(const Duration(hours: 5)).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  Set<int> get activeDays => {
        for (final row in reports)
          if (row['status'] == 'verified' &&
              row['members'].contains(userId) &&
              _verifiedDays.containsKey(_keyFor(row)))
            _verifiedDays[_keyFor(row)]!,
      };
  int get streak {
    final days = activeDays;
    var day = today;
    if (!days.contains(day)) day--;
    var count = 0;
    while (days.contains(day--)) {
      count++;
    }
    return count;
  }

  int get xp => bags
      .where((b) => b['owner'] == userId && b['status'] == 'weighed')
      .fold<int>(0, (sum, b) => sum + (b['xp'] as int));

  Future<void> load() async {
    await _writes;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      await reset();
      return;
    }
    _loadLocal(raw);
    _persisted = raw;
    notifyListeners();
  }

  void _loadLocal(String raw) {
    final local = jsonDecode(raw) as Map<String, dynamic>;
    _apply(local);
    _stopped
      ..clear()
      ..addAll(List<String>.from(local['stops'] ?? []));
    _verifiedDays
      ..clear()
      ..addAll(Map<String, int>.from(local['days'] ?? {}));
    _rechecks
      ..clear()
      ..addAll(Map<String, dynamic>.from(local['rechecks'] ?? {}));
  }

  /// JSON deep copy. Role 1 owns transport and server version checks.
  Map<String, dynamic> snapshot() =>
      jsonDecode(jsonEncode(_data())) as Map<String, dynamic>;

  Map<String, dynamic> _data() => {
        'hot': hot,
        'userId': userId,
        'reports': reports,
        'bags': bags,
      };

  /// Only restore validated, current demo snapshots, never untrusted input.
  Future<void> restore(Map<String, dynamic> state) async {
    _ready();
    _apply(jsonDecode(jsonEncode(state)) as Map<String, dynamic>);
    _focused = null;
    final present = reports.map(_keyFor).toSet();
    _stopped.retainAll(present);
    _verifiedDays.removeWhere((key, _) => !present.contains(key));
    _rechecks.removeWhere((key, _) => !present.contains(key));
    await _save();
  }

  void _apply(Map<String, dynamic> state) {
    final savedReports =
        List<Map<String, dynamic>>.from(state['reports'] as List);
    for (final r in savedReports) {
      r['members'] = List<String>.from(r['members'] as List);
    }
    reports
      ..clear()
      ..addAll(savedReports);
    bags
      ..clear()
      ..addAll(List<Map<String, dynamic>>.from(state['bags'] as List));
    _user = state['userId'] as String;
    _hot = state['hot'] as bool;
  }

  Future<void> reset() async {
    _ready();
    _focused = null;
    _stopped.clear();
    _verifiedDays.clear();
    _rechecks.clear();
    _user = 'muiz';
    _hot = true;
    bags.clear();
    reports
      ..clear()
      ..add({
        'id': 'r1',
        'title': 'Café courtyard',
        'lat': 24.943,
        'lng': 67.045,
        'photo': '',
        'note': 'North Nazimabad · Dry bottles and cans · East desk drop-off',
        'ai': '',
        'status': 'open',
        'lead': '',
        'members': <String>[],
        'after': '',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
    if (parkDemo) {
      reports.insert(0, {
        ...reports.single,
        'id': 'r2',
        'title': 'Frere Hall Garden',
        'lat': 24.847,
        'lng': 67.033,
        'note':
            'Karachi · Park cleanup · Staged dry cups and bottles · East desk drop-off',
        'members': <String>[],
      });
    }
    await _save();
  }

  void _ready() => _check(!_saving, 'Saving changes. Try again in a moment.');

  Future<void> _save() {
    _saving = true;
    final snapshot = jsonEncode({
      ..._data(),
      'stops': _stopped.toList(),
      'days': _verifiedDays,
      'rechecks': _rechecks
    });
    final write = _writes.then<void>((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(_key, snapshot)) {
          throw StateError('Device save failed.');
        }
        _persisted = snapshot;
        _revision++;
      } catch (_) {
        if (_persisted != null) _loadLocal(_persisted!);
        throw StateError(
            'Could not save on this device. Free space and retry.');
      } finally {
        _saving = false;
        notifyListeners();
      }
    });
    // Let later writes run after a failure. The caller still sees the error.
    _writes = write.catchError((Object _) {});
    return write;
  }

  void _check(bool ok, String message) {
    if (!ok) throw StateError(message);
  }

  Map<String, dynamic> _site(String id, String status) {
    _ready();
    final row = reports.firstWhere((r) => r['id'] == id,
        orElse: () => throw StateError('Report not found.'));
    _check(row['status'] == status, 'Mission changed. Refresh its details.');
    return row;
  }

  Map<String, dynamic> _bag(String code) {
    _ready();
    return bags.firstWhere(
      (b) => b['code'] == code.trim().toUpperCase(),
      orElse: () => throw StateError('Unknown bag code.'),
    );
  }

  void _field(String id) {
    _check(!hot, 'Heat warning. Postpone outdoor work.');
    _check(!isStopped(id), 'Work stopped. Contact the organizer.');
  }

  Future<void> setHot(bool value) async {
    _ready();
    _hot = value;
    await _save();
  }

  Future<void> switchUser(String id) async {
    _ready();
    _check(id == 'muiz' || id == 'sara', 'Unknown demo volunteer.');
    _user = id;
    _focused = null;
    await _save();
  }

  Future<String> report({
    required String title,
    required double lat,
    required double lng,
    required String photo,
    required String note,
    required String ai,
  }) async {
    _ready();
    _check(title.trim().isNotEmpty && photo.trim().isNotEmpty,
        'Add a landmark and photo.');
    _check(lat.isFinite && lng.isFinite && lat.abs() <= 90 && lng.abs() <= 180,
        'Choose a valid location.');
    var nextId = reports.length + 1;
    while (reports.any((r) => r['id'] == 'r$nextId')) {
      nextId++;
    }
    final id = 'r$nextId';
    reports.insert(0, {
      'id': id,
      'title': title.trim(),
      'lat': lat,
      'lng': lng,
      'photo': photo,
      'note': note.trim(),
      'ai': ai,
      'status': 'pending',
      'lead': '',
      'members': <String>[],
      'after': '',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    await _save();
    return id;
  }

  Future<void> review(String reportId, bool approve) async {
    _site(reportId, 'pending')['status'] = approve ? 'open' : 'referred';
    await _save();
  }

  Future<void> claim(String reportId) async {
    _field(reportId);
    final r = _site(reportId, 'open');
    r['status'] = 'claimed';
    r['lead'] = userId;
    r['members'] = <String>[userId];
    await _save();
  }

  Future<void> join(String reportId) async {
    _field(reportId);
    final members = _site(reportId, 'claimed')['members'] as List<String>;
    _check(!members.contains(userId), 'Already on this team.');
    members.add(userId);
    await _save();
  }

  Future<void> done(String reportId, String afterPhoto) async {
    _field(reportId);
    final r = _site(reportId, 'claimed');
    _check(r['lead'] == userId, 'Only the lead can finish this mission.');
    _check(afterPhoto.trim().isNotEmpty, 'Add an after photo.');
    r['after'] = afterPhoto;
    r['status'] = 'submitted';
    await _save();
  }

  Future<void> verifySite(String reportId) async {
    final row = _site(reportId, 'submitted');
    row['status'] = 'verified';
    _verifiedDays[_keyFor(row)] = today;
    await _save();
  }

  Future<void> issue(String reportId, String code) async {
    _field(reportId);
    final r = _site(reportId, 'claimed');
    _check((r['members'] as List<String>).contains(userId), 'Join first.');
    final tag = code.trim().toUpperCase();
    _check(RegExp(r'^CC-[0-9]{6}$').hasMatch(tag),
        'Use CC and six digits, e.g. CC-000184.');
    _check(!bags.any((b) => b['code'] == tag), 'This tag was already issued.');
    bags.add({
      'code': tag,
      'reportId': reportId,
      'owner': userId,
      'status': 'issued',
      'pet': 0,
      'aluminium': 0,
      'cardboard': 0,
      'rejected': 0,
      'xp': 0,
    });
    await _save();
  }

  final Set<String> _moving = {};

  Future<void> advance(String code) async {
    final b = _bag(code);
    final tag = b['code'] as String;
    const steps = {
      'issued': 'handed',
      'handed': 'transit',
      'transit': 'received'
    };
    final next = steps[b['status']];
    if (next == null) throw StateError('No further handover step.');
    _check(_moving.add(tag), 'Transfer in progress.');
    try {
      b['status'] = next;
      await _save();
    } finally {
      _moving.remove(tag);
    }
  }

  Future<void> weigh(
    String code, {
    required int pet,
    required int aluminium,
    required int cardboard,
    required int rejected,
  }) async {
    final b = _bag(code);
    _check(b['status'] == 'received', 'Only unweighed received bags qualify.');
    final weights = [pet, aluminium, cardboard, rejected];
    _check(
        weights.every((g) => g >= 0 && g <= 1000000) &&
            weights.any((g) => g > 0),
        'Use non-negative grams and a positive total.');
    b.addAll({
      'pet': pet,
      'aluminium': aluminium,
      'cardboard': cardboard,
      'rejected': rejected,
      'xp': (pet * 40 ~/ 1000) +
          (aluminium * 100 ~/ 1000) +
          (cardboard * 20 ~/ 1000),
      'status': 'weighed',
    });
    await _save();
  }
}
