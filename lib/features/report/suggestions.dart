import 'dart:convert';

import 'package:http/http.dart' as http;

class Suggestions {
  const Suggestions({
    this.apiBase = const String.fromEnvironment('API_BASE'),
    this.token = const String.fromEnvironment('DEMO_TOKEN'),
    this.client,
    this.timeout = const Duration(seconds: 10),
  });

  final String apiBase;
  final String token;
  final http.Client? client;
  final Duration timeout;

  bool get available {
    final uri = Uri.tryParse(apiBase);
    if (token.trim().isEmpty ||
        uri == null ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty) {
      return false;
    }
    return uri.scheme == 'https' ||
        (uri.scheme == 'http' &&
            const {'localhost', '127.0.0.1', '::1'}.contains(uri.host));
  }

  /// Send only the crop shown to the volunteer. Never submit location or identity.
  Future<String?> analyze(String crop) async {
    if (!available || crop.isEmpty || crop.length > 1500000) return null;
    final endpoint = Uri.parse('$apiBase/api/analyze');
    final post = client?.post ?? http.post;
    try {
      final response = await post(
        endpoint,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'photo': crop}),
      ).timeout(timeout);
      if (response.statusCode != 200) return null;
      final result = jsonDecode(utf8.decode(response.bodyBytes));
      if (result is! Map || result['suggestion'] is! String) return null;
      final labels =
          (result['suggestion'] as String).split(',').map((s) => s.trim());
      const materials = {'PET', 'aluminium', 'cardboard', 'unknown'};
      return labels.every(materials.contains)
          ? labels.toSet().join(', ')
          : null;
    } on Exception {
      return null;
    }
  }
}
