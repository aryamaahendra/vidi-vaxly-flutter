import 'dart:convert';
import 'dart:io';

/// Live API Smoke Gate for Vidi-Vaxly Mobile/Desktop backend.
/// Connects to http://localhost:3099, logs in as Staff or Admin,
/// and verifies critical endpoints across clinical modules.
void main(List<String> args) async {
  final baseUrl = args.isNotEmpty ? args[0] : 'http://localhost:3099';
  final client = HttpClient();

  void log(String message) {
    // ignore: avoid_print
    print('[LIVE SMOKE GATE] $message');
  }

  log('Target backend: $baseUrl');

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Map<String, String>? extraHeaders,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    if (token != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    if (extraHeaders != null) {
      extraHeaders.forEach((k, v) => req.headers.set(k, v));
    }
    if (body != null) {
      req.write(jsonEncode(body));
    }
    final resp = await req.close();
    final respBody = await utf8.decodeStream(resp);
    if (resp.statusCode >= 400) {
      throw HttpException(
        'POST $path failed with status ${resp.statusCode}: $respBody',
        uri: uri,
      );
    }
    if (respBody.isEmpty) return {};
    return jsonDecode(respBody) as Map<String, dynamic>;
  }

  Future<dynamic> get(String path, {String? token}) async {
    final uri = Uri.parse('$baseUrl$path');
    final req = await client.getUrl(uri);
    if (token != null) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    final resp = await req.close();
    final respBody = await utf8.decodeStream(resp);
    if (resp.statusCode >= 400) {
      throw HttpException(
        'GET $path failed with status ${resp.statusCode}: $respBody',
        uri: uri,
      );
    }
    if (respBody.isEmpty) return {};
    return jsonDecode(respBody);
  }

  try {
    // 1. Health check
    log('1. Checking server health...');
    final healthReq = await client.getUrl(Uri.parse('$baseUrl/api/health'));
    final healthResp = await healthReq.close();
    if (healthResp.statusCode != 200) {
      throw Exception('Server not healthy: status ${healthResp.statusCode}');
    }
    log('   -> Server healthy');

    // 2. Sign In (Admin / Staff)
    log('2. Authenticating via /api/auth/sign-in/email...');
    String token;
    String userRole;
    try {
      final loginRes = await post(
        '/api/auth/sign-in/email',
        body: {'email': 'super@admin.com', 'password': 'password123'},
      );
      token = loginRes['token'] as String;
      userRole = (loginRes['user'] as Map<String, dynamic>)['role'] as String;
      log('   -> Authenticated as super@admin.com (Role: $userRole)');
    } catch (_) {
      final loginRes = await post(
        '/api/auth/sign-in/email',
        body: {'email': 'admin@vidi-vaxly.local', 'password': 'password123'},
      );
      token = loginRes['token'] as String;
      userRole = (loginRes['user'] as Map<String, dynamic>)['role'] as String;
      log('   -> Authenticated as admin@vidi-vaxly.local (Role: $userRole)');
    }

    // 3. /api/v1/auth/me
    log('3. Fetching /api/v1/auth/me...');
    final me =
        await get('/api/v1/auth/me', token: token) as Map<String, dynamic>;
    log(
      '   -> Current User: ${me['name']} (${me['email']}), Status: ${me['status']}',
    );

    // 4. Reference Catalogs (/api/v1/meta/catalogs)
    log('4. Fetching /api/v1/meta/catalogs...');
    final catalogs = await get(
      '/api/v1/meta/catalogs',
      token: token,
    ) as Map<String, dynamic>;
    final vaccines = catalogs['vaccines'] as List<dynamic>? ?? [];
    final reactionTypes = catalogs['reactionTypes'] as List<dynamic>? ?? [];
    log(
      '   -> Catalogs: ${vaccines.length} vaccines, ${reactionTypes.length} reaction types',
    );

    // 5. Wilayah cascade (/api/v1/wilayah)
    log('5. Fetching /api/v1/wilayah cascade...');
    final wilayahRes = await get(
      '/api/v1/wilayah?level=PROVINSI',
      token: token,
    );
    final provinces = wilayahRes is Map<String, dynamic>
        ? (wilayahRes['items'] as List<dynamic>? ?? [])
        : (wilayahRes as List<dynamic>? ?? []);
    log('   -> Provinces loaded: ${provinces.length}');
    // 6. Children roster (/api/v1/children)
    log('6. Fetching /api/v1/children...');
    final childrenRes = await get(
      '/api/v1/children?page=1&pageSize=5',
      token: token,
    ) as Map<String, dynamic>;
    final children = childrenRes['items'] as List<dynamic>? ?? [];
    log(
      '   -> Children returned: ${children.length} of ${childrenRes['total']} total',
    );

    if (children.isNotEmpty) {
      final firstChild = children.first as Map<String, dynamic>;
      final childId = firstChild['id'] as String;
      final mrid = firstChild['medicalRecordId'] as String;

      // 7. Child Details & KMS Cards
      log('7. Fetching details & KMS cards for child $childId ($mrid)...');
      final detail = await get(
        '/api/v1/children/$childId',
        token: token,
      ) as Map<String, dynamic>;
      log('   -> Child Detail: ${detail['name']}, NIK: ${detail['nik']}');

      // Triage lookup
      log('8. Fetching /api/v1/children/lookup/$mrid...');
      final triage = await get(
        '/api/v1/children/lookup/$mrid',
        token: token,
      ) as Map<String, dynamic>;
      log(
        '   -> Triage status: ${(triage['immunizationStatus'] as Map<String, dynamic>?)?['childOverallStatus']}',
      );
    }

    // 9. Overdue Immunizations (/api/v1/immunizations/overdue)
    log('9. Fetching /api/v1/immunizations/overdue...');
    final overdueRes = await get(
      '/api/v1/immunizations/overdue?page=1&pageSize=5',
      token: token,
    ) as Map<String, dynamic>;
    final overdueItems =
        (overdueRes['data'] ?? overdueRes['items']) as List<dynamic>? ?? [];
    log('   -> Overdue list: ${overdueItems.length} children');
    // 10. Sign Out (/api/auth/sign-out)
    log('10. Signing out...');
    await post('/api/auth/sign-out', token: token);
    log('   -> Session terminated cleanly');

    log('All live smoke verification gates passed successfully!');
    exit(0);
  } catch (e, stack) {
    log('GATE FAILED: $e');
    // ignore: avoid_print
    print(stack);
    exit(1);
  } finally {
    client.close();
  }
}
