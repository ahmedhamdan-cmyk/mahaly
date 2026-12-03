import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'local_server.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BusinessErpRoot());
}

class BusinessErpRoot extends StatefulWidget {
  const BusinessErpRoot({super.key});

  @override
  State<BusinessErpRoot> createState() => _BusinessErpRootState();
}

class _BusinessErpRootState extends State<BusinessErpRoot> {
  final LocalWebAppServer _server = LocalWebAppServer();
  String? _serverUrl;
  String? _bootError;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      await _server.start();
      if (!mounted) return;
      setState(() {
        _serverUrl = _server.url;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _bootError = err.toString();
      });
    }
  }

  @override
  void dispose() {
    _server.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _server.meta.appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF12A154),
        useMaterial3: true,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: _bootError != null
            ? _ErrorView(
                message: _bootError!,
                onRetry: () {
                  setState(() {
                    _bootError = null;
                  });
                  _boot();
                },
              )
            : _serverUrl == null
                ? _SplashView(appName: _server.meta.appName)
                : ErpWebShell(
                    serverUrl: _serverUrl!,
                  ),
      ),
    );
  }
}

class _SplashView extends StatelessWidget {
  final String appName;
  const _SplashView({required this.appName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/app_icon.png',
                width: 88,
                height: 88,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.storefront_rounded,
                  size: 72,
                  color: Color(0xFF12A154),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              appName,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Color(0xFF12A154),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'جاري تشغيل النظام وفتح قاعدة البيانات المحلية...',
              style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 54, color: Color(0xFFDC2626)),
                const SizedBox(height: 14),
                const Text(
                  'تعذر تشغيل البرنامج محلياً',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ErpWebShell extends StatefulWidget {
  final String serverUrl;

  const ErpWebShell({
    super.key,
    required this.serverUrl,
  });

  @override
  State<ErpWebShell> createState() => _ErpWebShellState();
}

class _ErpWebShellState extends State<ErpWebShell> {
  InAppWebViewController? _controller;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Stack(
          children: [
            InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(widget.serverUrl)),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                domStorageEnabled: true,
                databaseEnabled: true,
                supportMultipleWindows: true,
                javaScriptCanOpenWindowsAutomatically: true,
                useOnDownloadStart: true,
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                isInspectable: kDebugMode,
              ),
              onWebViewCreated: (controller) {
                _controller = controller;
              },
              onProgressChanged: (controller, progress) {
                if (!mounted) return;
                setState(() {
                  _progress = progress / 100.0;
                });
              },
              onCreateWindow: (controller, createWindowAction) async {
                if (!mounted) return false;
                await showDialog<void>(
                  context: context,
                  builder: (dialogContext) {
                    InAppWebViewController? popupCtrl;
                    return Dialog(
                      insetPadding: const EdgeInsets.all(20),
                      clipBehavior: Clip.antiAlias,
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width * 0.85,
                        height: MediaQuery.of(context).size.height * 0.85,
                        child: Column(
                          children: [
                            Container(
                              color: const Color(0xFF12A154),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'معاينة وطباعة',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () {
                                      popupCtrl?.evaluateJavascript(
                                        source: 'window.print();',
                                      );
                                    },
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.print, size: 18),
                                    label: const Text('طباعة'),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(),
                                    icon: const Icon(Icons.close, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: InAppWebView(
                                windowId: createWindowAction.windowId,
                                initialSettings: InAppWebViewSettings(
                                  javaScriptEnabled: true,
                                  javaScriptCanOpenWindowsAutomatically: true,
                                ),
                                onWebViewCreated: (ctrl) {
                                  popupCtrl = ctrl;
                                },
                                onCloseWindow: (_) {
                                  if (dialogContext.mounted &&
                                      Navigator.of(dialogContext).canPop()) {
                                    Navigator.of(dialogContext).pop();
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
                return true;
              },
              onDownloadStartRequest: (controller, request) async {
                await _handleDownload(request);
              },
            ),
            if (_progress < 1.0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 2.5,
                  color: const Color(0xFF12A154),
                  backgroundColor: Colors.transparent,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDownload(DownloadStartRequest request) async {
    final rawUrl = request.url.toString();
    final suggestedName =
        (request.suggestedFilename?.trim().isNotEmpty == true)
            ? request.suggestedFilename!.trim()
            : 'export-${DateTime.now().millisecondsSinceEpoch}';

    try {
      Uint8List? bytes;

      if (rawUrl.startsWith('data:')) {
        final commaIdx = rawUrl.indexOf(',');
        if (commaIdx != -1) {
          final meta = rawUrl.substring(0, commaIdx);
          final data = rawUrl.substring(commaIdx + 1);
          if (meta.contains(';base64')) {
            bytes = base64Decode(data);
          } else {
            bytes = Uint8List.fromList(utf8.encode(Uri.decodeComponent(data)));
          }
        }
      } else if (rawUrl.startsWith('blob:') && _controller != null) {
        final result = await _controller!.callAsyncJavaScript(
          functionBody: '''
            const response = await fetch(blobUrl);
            const blob = await response.blob();
            return await new Promise((resolve, reject) => {
              const reader = new FileReader();
              reader.onloadend = () => resolve(reader.result);
              reader.onerror = () => reject(new Error('Blob read failed'));
              reader.readAsDataURL(blob);
            });
          ''',
          arguments: {'blobUrl': rawUrl},
        );
        final dataUrl = result?.value?.toString() ?? '';
        final commaIdx = dataUrl.indexOf(',');
        if (commaIdx != -1) {
          bytes = base64Decode(dataUrl.substring(commaIdx + 1));
        }
      } else if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
        final client = HttpClient();
        try {
          final req = await client.getUrl(Uri.parse(rawUrl));
          final resp = await req.close();
          if (resp.statusCode == 200) {
            final chunks = <int>[];
            await for (final chunk in resp) {
              chunks.addAll(chunk);
            }
            bytes = Uint8List.fromList(chunks);
          }
        } finally {
          client.close();
        }
      }

      if (bytes == null || bytes.isEmpty) {
        return;
      }

      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        final savePath = await FilePicker.platform.saveFile(
          dialogTitle: 'حفظ الملف',
          fileName: suggestedName,
          lockParentWindow: true,
        );
        if (savePath == null || savePath.isEmpty) return;
        await File(savePath).writeAsBytes(bytes, flush: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم حفظ الملف بنجاح: $savePath')),
          );
        }
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$suggestedName');
        await file.writeAsBytes(bytes, flush: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم حفظ الملف في: ${file.path}')),
          );
        }
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ الملف: $err')),
        );
      }
    }
  }
}
