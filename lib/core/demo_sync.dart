import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';

class Conflict implements Exception {}

typedef Backup = ({int version, Map<String, dynamic> state});

class DemoSync {
  DemoSync({
    this.base = const String.fromEnvironment('API_BASE'),
    this.token = const String.fromEnvironment('DEMO_TOKEN'),
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final String base;
  final String token;
  final http.Client _client;
  final Duration timeout;
  String get _versionKey => 'demo_version:$base';
  static const limit = 6 * 1024 * 1024;

  bool get configured {
    final uri = Uri.tryParse(base);
    if (token.trim().isEmpty ||
        uri == null ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty) return false;
    return uri.scheme == 'https' ||
        (uri.scheme == 'http' &&
            const {'localhost', '127.0.0.1', '::1'}.contains(uri.host));
  }

  Future<Backup> _request([Map<String, dynamic>? body]) async {
    if (!configured)
      throw StateError('Local only. No demo service configured.');
    final uri = Uri.parse('$base/api/demo');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json'
    };
    final data = body == null ? null : utf8.encode(jsonEncode(body));
    if (data != null && data.length > limit) {
      throw StateError(
          'Backup exceeds 6 MiB. Keep this rehearsal on this device.');
    }
    final response = await (data == null
            ? _client.get(uri, headers: headers)
            : _client.put(uri, headers: headers, body: data))
        .timeout(timeout);
    if (response.statusCode == 409) throw Conflict();
    if (response.statusCode != 200) {
      throw StateError(
          'Service returned ${response.statusCode}. Check setup and retry.');
    }
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map || json['version'] is! int) throw const FormatException();
    if (json['version'] == 0 && json['state'] == null)
      throw StateError('No saved demo yet.');
    final version = json['version'] as int;
    if (version < 1 || json['state'] is! Map<String, dynamic>)
      throw const FormatException();
    final state = json['state'] as Map<String, dynamic>;
    validateBackup(state);
    return (state: state, version: version);
  }

  Future<int> save(Store store) async {
    final prefs = await SharedPreferences.getInstance();
    if (store.saving) throw StateError('Finish the current save first.');
    final version = prefs.getInt(_versionKey) ?? 0;
    final result =
        await _request({'version': version, 'state': store.snapshot()});
    if (result.version != version + 1) throw const FormatException();
    await _remember(prefs, result.version);
    return result.version;
  }

  Future<Backup> read() => _request();

  Future<void> restore(Store store, Backup backup, int revision) async {
    final prefs = await SharedPreferences.getInstance();
    if (store.revision != revision || store.saving) {
      throw StateError('Local data changed. Review the backup again.');
    }
    validateBackup(backup.state);
    await store.restore({...backup.state, 'userId': store.userId});
    await _remember(prefs, backup.version);
  }

  Future<void> _remember(SharedPreferences prefs, int version) async {
    if (!await prefs.setInt(_versionKey, version)) {
      throw StateError(
          'Could not remember the service version. Review the backup again.');
    }
  }

  void close() => _client.close();
}

/// Check the v1 schema, references and ledger before touching any local data.
void validateBackup(Map<String, dynamic> state) {
  void require(bool ok) {
    if (!ok) throw const FormatException('Invalid demo backup.');
  }

  bool shape(dynamic obj, String names) {
    final fields = names.split(' ');
    return obj is Map<String, dynamic> &&
        obj.length == fields.length &&
        fields.every(obj.containsKey);
  }

  bool coordinate(dynamic n, int limit) =>
      n is num && n.isFinite && n.abs() <= limit;
  const people = ['muiz', 'sara'];
  require(shape(state, 'hot userId reports bags') &&
      state['hot'] is bool &&
      people.contains(state['userId']) &&
      state['reports'] is List &&
      state['bags'] is List);
  final sites = <String, List>{};
  for (final r in state['reports']) {
    require(shape(r,
        'id title lat lng photo note ai status lead members after createdAt'));
    require([
      'id',
      'title',
      'photo',
      'note',
      'ai',
      'status',
      'lead',
      'after',
      'createdAt'
    ].every((key) => r[key] is String));
    require(RegExp(r'^r[1-9][0-9]*$').hasMatch(r['id']) &&
        !sites.containsKey(r['id']) &&
        r['title'].trim().isNotEmpty &&
        DateTime.tryParse(r['createdAt']) != null &&
        coordinate(r['lat'], 90) &&
        coordinate(r['lng'], 180));
    require(['pending', 'referred', 'open', 'claimed', 'submitted', 'verified']
            .contains(r['status']) &&
        r['members'] is List);
    final members = r['members'] as List;
    require(members.every(people.contains) &&
        members.toSet().length == members.length);
    final finished = ['submitted', 'verified'].contains(r['status']);
    require(finished || r['status'] == 'claimed'
        ? members.contains(r['lead'])
        : members.isEmpty && r['lead'] == '');
    if (finished) require(r['after'].trim().isNotEmpty);
    sites[r['id']] = members;
  }
  final codes = <String>{};
  for (final b in state['bags']) {
    require(shape(
        b, 'code reportId owner status pet aluminium cardboard rejected xp'));
    require(b['code'] is String &&
        RegExp(r'^CC-[0-9]{6}$').hasMatch(b['code']) &&
        codes.add(b['code']) &&
        sites[b['reportId']]?.contains(b['owner']) == true &&
        ['issued', 'handed', 'transit', 'received', 'weighed']
            .contains(b['status']));
    final grams = [b['pet'], b['aluminium'], b['cardboard'], b['rejected']];
    require(grams.every((n) => n is int && n >= 0 && n <= 1000000) &&
        grams.any((n) => n > 0) == (b['status'] == 'weighed') &&
        b['xp'] is int);
    require(b['xp'] ==
        (b['pet'] * 40 ~/ 1000) +
            (b['aluminium'] * 100 ~/ 1000) +
            (b['cardboard'] * 20 ~/ 1000));
  }
}
