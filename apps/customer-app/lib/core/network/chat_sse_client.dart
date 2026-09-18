import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../config/device_config.dart';
import '../storage/token_storage.dart';

typedef ChatSseEventHandler = void Function(Map<String, dynamic> event);

/// Long-lived Server-Sent Events client for realtime chat updates.
class ChatSseClient {
  ChatSseClient(this._tokenStorage);

  final TokenStorage _tokenStorage;

  HttpClient? _httpClient;
  HttpClientRequest? _request;
  StreamSubscription<String>? _subscription;
  Timer? _reconnectTimer;
  var _disposed = false;
  String? _path;
  ChatSseEventHandler? _onEvent;

  Future<void> connect({
    required String path,
    required ChatSseEventHandler onEvent,
  }) async {
    _path = path;
    _onEvent = onEvent;
    _disposed = false;
    unawaited(_open());
  }

  Future<void> _open() async {
    await _closeSocket();
    if (_disposed || _path == null || _onEvent == null) return;

    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      _scheduleReconnect();
      return;
    }

    final uri = Uri.parse('${DeviceConfig.apiBaseUrl}$_path');
    final client = HttpClient();
    _httpClient = client;

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      _request = request;

      final response = await request.close();
      if (response.statusCode != 200) {
        await response.drain<void>();
        _scheduleReconnect();
        return;
      }

      var eventName = 'message';
      final dataBuffer = StringBuffer();

      _subscription = response
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) {
              if (line.isEmpty) {
                if (dataBuffer.isNotEmpty) {
                  final raw = dataBuffer.toString();
                  dataBuffer.clear();
                  try {
                    final decoded = jsonDecode(raw);
                    if (decoded is Map<String, dynamic>) {
                      _onEvent!(decoded);
                    }
                  } catch (_) {
                    // Ignore malformed payloads.
                  }
                }
                eventName = 'message';
                return;
              }

              if (line.startsWith(':')) return;
              if (line.startsWith('event:')) {
                eventName = line.substring(6).trim();
                return;
              }
              if (line.startsWith('data:')) {
                if (dataBuffer.isNotEmpty) dataBuffer.writeln();
                dataBuffer.write(line.substring(5).trimLeft());
                return;
              }
              // Unused fields (id/retry) are ignored intentionally.
              if (eventName.isEmpty) {
                eventName = 'message';
              }
            },
            onError: (_) => _scheduleReconnect(),
            onDone: () => _scheduleReconnect(),
            cancelOnError: true,
          );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      if (!_disposed) {
        unawaited(_open());
      }
    });
  }

  Future<void> _closeSocket() async {
    final subscription = _subscription;
    _subscription = null;
    try {
      _request?.abort();
    } catch (_) {}
    _request = null;
    _httpClient?.close(force: true);
    _httpClient = null;
    // HttpClient SSE cancel waits for the server to close; abort first and
    // don't block chat open/close on that hang.
    unawaited(subscription?.cancel());
  }

  Future<void> dispose() async {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocket();
  }
}
