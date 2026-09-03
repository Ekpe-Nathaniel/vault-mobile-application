import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../config/server_config.dart';

/// Readiness helper for the embedded Python backend (VaultBackendService)
/// which serves the API on 127.0.0.1:8000 inside the app process.
class BackendGateway {
  BackendGateway._();

  static const MethodChannel _channel = MethodChannel('vault/backend');

  static Future<bool> isReady() async {
    final uri = Uri.parse('${ServerConfig.baseUrl}/health');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 2);
    try {
      final request = await client.getUrl(uri);
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Polls GET /health until the backend responds or [timeout] elapses.
  ///
  /// Throws [SocketException] when the backend never becomes reachable.
  static Future<void> waitUntilReady({
    Duration timeout = const Duration(seconds: 45),
    Duration pollInterval = const Duration(milliseconds: 400),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (await isReady()) return;
      await Future<void>.delayed(pollInterval);
    }
    throw const SocketException('Local backend not ready');
  }

  /// Reads the tail of the startup log written by the Kotlin service and
  /// the Python `server.py` entrypoint. Prefers the Android MethodChannel,
  /// falling back to reading the file directly.
  static Future<String> readLogTail({int maxLines = 50}) async {
    var content = '';
    try {
      final dynamic raw = await _channel.invokeMethod<String>('getBackendLog');
      if (raw is String) content = raw;
    } catch (_) {}
    if (content.trim().isEmpty) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/backend.log');
        if (await file.exists()) {
          content = await file.readAsString();
        }
      } catch (_) {}
    }
    if (content.trim().isEmpty) return '(no backend log yet)';
    final lines = content.split('\n');
    final start = lines.length > maxLines ? lines.length - maxLines : 0;
    return lines.sublist(start).join('\n');
  }
}
