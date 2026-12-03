import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class AppMetaInfo {
  final String version;
  final String appName;
  final String appShortName;
  final String appTitle;

  const AppMetaInfo({
    required this.version,
    required this.appName,
    required this.appShortName,
    required this.appTitle,
  });

  static const AppMetaInfo fallback = AppMetaInfo(
    version: '1.1.0',
    appName: 'ابو عمر لإدارة الأعمال',
    appShortName: 'ابو عمر',
    appTitle: 'ابو عمر لإدارة الأعمال',
  );
}

class LocalWebAppServer {
  HttpServer? _server;
  late final Set<String> _webAssets;
  late final File _dbFile;
  AppMetaInfo meta = AppMetaInfo.fallback;

  String get url {
    final s = _server;
    if (s == null) {
      throw StateError('LocalWebAppServer has not been started.');
    }
    return 'http://127.0.0.1:${s.port}';
  }

  File get dbFile => _dbFile;

  Future<void> start() async {
    await _loadMeta();
    await _loadWebAssetManifest();
    await _prepareDiskDatabase();

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handleRequest, onError: (_) {});
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    if (s != null) {
      await s.close(force: true);
    }
  }

  Future<void> _loadMeta() async {
    try {
      final raw = await rootBundle.loadString('assets/app-meta.json');
      final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
      meta = AppMetaInfo(
        version: (jsonMap['version'] as String?)?.trim().isNotEmpty == true
            ? (jsonMap['version'] as String).trim()
            : AppMetaInfo.fallback.version,
        appName: (jsonMap['appName'] as String?)?.trim().isNotEmpty == true
            ? (jsonMap['appName'] as String).trim()
            : AppMetaInfo.fallback.appName,
        appShortName: (jsonMap['appShortName'] as String?)?.trim().isNotEmpty == true
            ? (jsonMap['appShortName'] as String).trim()
            : AppMetaInfo.fallback.appShortName,
        appTitle: (jsonMap['appTitle'] as String?)?.trim().isNotEmpty == true
            ? (jsonMap['appTitle'] as String).trim()
            : AppMetaInfo.fallback.appTitle,
      );
    } catch (_) {
      meta = AppMetaInfo.fallback;
    }
  }

  Future<void> _loadWebAssetManifest() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    _webAssets = manifest
        .listAssets()
        .where((key) => key.startsWith('assets/web/'))
        .toSet();
  }

  Future<void> _prepareDiskDatabase() async {
    final supportDir = await getApplicationSupportDirectory();
    final dataDir = Directory('${supportDir.path}${Platform.pathSeparator}data');
    if (!await dataDir.exists()) {
      await dataDir.create(recursive: true);
    }
    _dbFile = File('${dataDir.path}${Platform.pathSeparator}sahl-db.json');

    if (!await _dbFile.exists()) {
      if (_webAssets.contains('assets/web/seed-db.json')) {
        final seedJson = await rootBundle.loadString('assets/web/seed-db.json');
        await _atomicWriteDb(seedJson);
      }
    }
  }

  Future<void> _atomicWriteDb(String jsonText) async {
    final tmpFile = File('${_dbFile.path}.tmp');
    await tmpFile.writeAsString(jsonText, flush: true);
    if (await _dbFile.exists()) {
      await _dbFile.delete();
    }
    await tmpFile.rename(_dbFile.path);
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final res = request.response;
    try {
      final path = request.uri.path;

      if (path == '/api/health') {
        res.statusCode = HttpStatus.ok;
        res.headers.contentType = ContentType.json;
        res.headers.set('X-Sahl-Storage', 'flutter-disk');
        res.write(jsonEncode({'ok': true, 'mode': 'flutter-disk'}));
        await res.close();
        return;
      }

      if (path == '/api/db' && request.method == 'GET') {
        res.headers.contentType = ContentType.json;
        res.headers.set('Cache-Control', 'no-store, no-cache, must-revalidate');
        res.headers.set('X-Sahl-Storage', 'flutter-disk');
        res.headers.set('X-Sahl-Host-Matched', '1');
        res.headers.set('X-Sahl-Device-Authorized', '1');
        if (await _dbFile.exists()) {
          final contents = await _dbFile.readAsString();
          res.statusCode = HttpStatus.ok;
          res.write(contents);
        } else if (_webAssets.contains('assets/web/seed-db.json')) {
          final seed = await rootBundle.loadString('assets/web/seed-db.json');
          await _atomicWriteDb(seed);
          res.statusCode = HttpStatus.ok;
          res.write(seed);
        } else {
          res.statusCode = HttpStatus.notFound;
          res.write(jsonEncode({'error': 'Database file not found'}));
        }
        await res.close();
        return;
      }

      if (path == '/api/desktop/storage' && request.method == 'POST') {
        final bodyStr = await utf8.decoder.bind(request).join();
        final decoded = jsonDecode(bodyStr);
        if (decoded is! Map<String, dynamic> ||
            decoded['settings'] == null ||
            decoded['items'] is! List) {
          res.statusCode = HttpStatus.badRequest;
          res.headers.contentType = ContentType.json;
          res.write(jsonEncode({'error': 'Invalid database snapshot'}));
          await res.close();
          return;
        }
        await _atomicWriteDb(const JsonEncoder.withIndent('  ').convert(decoded));
        res.statusCode = HttpStatus.ok;
        res.headers.contentType = ContentType.json;
        res.headers.set('X-Sahl-Storage', 'flutter-disk');
        res.write(jsonEncode({'ok': true}));
        await res.close();
        return;
      }

      if (path == '/api/print-view' && request.method == 'POST') {
        final bodyStr = await utf8.decoder.bind(request).join();
        final params = Uri.splitQueryString(bodyStr);
        final title = _escapeHtml(params['title'] ?? 'طباعة مستند');
        final styles = _stripUnsafeHtml(params['styles'] ?? '');
        final html = _stripUnsafeHtml(params['html'] ?? '');
        res.statusCode = HttpStatus.ok;
        res.headers.contentType = ContentType.html;
        res.write(_buildPrintDocument(title, styles, html));
        await res.close();
        return;
      }

      // Serve static bundled web assets
      String cleanPath = path.startsWith('/') ? path.substring(1) : path;
      if (cleanPath.isEmpty) {
        cleanPath = 'index.html';
      }

      String assetKey = 'assets/web/$cleanPath';
      if (!_webAssets.contains(assetKey)) {
        // SPA history fallback for non-API routes
        if (!path.startsWith('/api/')) {
          assetKey = 'assets/web/index.html';
        } else {
          res.statusCode = HttpStatus.notFound;
          res.headers.contentType = ContentType.json;
          res.write(jsonEncode({'error': 'Not found'}));
          await res.close();
          return;
        }
      }

      final byteData = await rootBundle.load(assetKey);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      res.statusCode = HttpStatus.ok;
      res.headers.set('Content-Type', _contentTypeFor(assetKey));
      if (assetKey.endsWith('index.html') ||
          assetKey.endsWith('sw.js') ||
          assetKey.endsWith('manifest.webmanifest')) {
        res.headers.set('Cache-Control', 'no-store, no-cache, must-revalidate');
      } else {
        res.headers.set('Cache-Control', 'public, max-age=31536000, immutable');
      }
      res.add(bytes);
      await res.close();
    } catch (e) {
      res.statusCode = HttpStatus.internalServerError;
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode({'error': e.toString()}));
      await res.close();
    }
  }

  String _contentTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.html')) return 'text/html; charset=utf-8';
    if (lower.endsWith('.js') || lower.endsWith('.mjs')) {
      return 'application/javascript; charset=utf-8';
    }
    if (lower.endsWith('.css')) return 'text/css; charset=utf-8';
    if (lower.endsWith('.json') || lower.endsWith('.webmanifest')) {
      return 'application/json; charset=utf-8';
    }
    if (lower.endsWith('.svg')) return 'image/svg+xml';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.ico')) return 'image/x-icon';
    if (lower.endsWith('.woff2')) return 'font/woff2';
    if (lower.endsWith('.woff')) return 'font/woff';
    if (lower.endsWith('.ttf')) return 'font/ttf';
    return 'application/octet-stream';
  }

  String _escapeHtml(String raw) {
    return raw
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  String _stripUnsafeHtml(String raw) {
    return raw
        .replaceAll(
          RegExp(r'<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'''\son[a-z]+\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]+)''', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '');
  }

  String _buildPrintDocument(String title, String styles, String html) {
    return '''<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>$title</title>
  $styles
  <style>
    html, body {
      height: auto !important;
      overflow: visible !important;
      background: #e5e7eb !important;
      margin: 0;
      padding: 0;
      direction: rtl;
    }
    .sahl-print-topbar {
      position: sticky;
      top: 0;
      z-index: 100;
      background: #12A154;
      color: #ffffff;
      padding: 10px 20px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      font-family: "Cairo", "Segoe UI", Tahoma, sans-serif;
      box-shadow: 0 2px 8px rgba(0, 0, 0, 0.16);
    }
    .sahl-print-sheet-wrap {
      padding: 20px;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 16px;
    }
    @media print {
      html, body { background: #ffffff !important; }
      .sahl-print-topbar { display: none !important; }
      .sahl-print-sheet-wrap { padding: 0 !important; display: block !important; }
    }
  </style>
</head>
<body>
  <div class="sahl-print-topbar">
    <div style="font-weight:700;font-size:14px;">$title</div>
    <button type="button" onclick="window.print()" style="background:#fff;color:#0f172a;border:1px solid #cbd5e1;padding:6px 18px;font-weight:700;font-size:13px;cursor:pointer;">طباعة الآن</button>
  </div>
  <div class="sahl-print-sheet-wrap">
    $html
  </div>
  <script>
    window.addEventListener('load', function () {
      setTimeout(function () { window.print(); }, 200);
    });
  </script>
</body>
</html>''';
  }
}
