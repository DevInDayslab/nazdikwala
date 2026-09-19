import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../config/device_config.dart';
import '../storage/token_storage.dart';
import 'api_availability.dart';

typedef ChatSseEventHandler = void Function(Map<String, dynamic> event);

/// Long-lived Server-Sent Events client for realtime chat and vendor ops.
class ChatSseClient {
  ChatSseClient(this._tokenStorage, {ApiAvailability? availability})
    : _availability = availability {
    _availability?.addListener(_onAvailabilityChanged);
  }

  final TokenStorage _tokenStorage;
  final ApiAvailability? _availability;

  HttpClient? _httpClient;
  HttpClientRequest? _request;
  StreamSubscription<String>? _subscription;
  Timer? _reconnectTimer;
  var _disposed = false;
  String? _path;
  ChatSseEventHandler? _onEvent;
  void Function(bool connected)? _onStatus;

  @visibleForTesting
  bool get hasPendingReconnect => _reconnectTimer?.isActive ?? false;

  Future<void> connect({
    required String path,
    required ChatSseEventHandler onEvent,
    void Function(bool connected)? onStatus,
  }) async {
    _path = path;
    _onEvent = onEvent;
    _onStatus = onStatus;
    _disposed = false;
    unawaited(_open());
  }

  Future<void> _open() async {
    await _closeSocket();
    if (_disposed || _path == null || _onEvent == null) return;
    if (_availability?.isUnreachable == true) {
      _onStatus?.call(false);
      return;
    }

    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      _scheduleReconnect();
      return;
    }

    final uri = Uri.parse('${DeviceConfig.apiBaseUrl}$_path');
    final client = HttpClient()..connectionTimeout = apiConnectTimeout;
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
        if (isUnreachableHttpStatus(response.statusCode)) {
          _availability?.markUnreachable();
        }
        _scheduleReconnect();
        return;
      }

      _onStatus?.call(true);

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
                return;
              }

              if (line.startsWith(':')) return;
              if (line.startsWith('event:')) return;
              if (line.startsWith('data:')) {
                if (dataBuffer.isNotEmpty) dataBuffer.writeln();
                dataBuffer.write(line.substring(5).trimLeft());
              }
            },
            onError: (_) {
              _availability?.markUnreachable();
              _scheduleReconnect();
            },
            onDone: () => _scheduleReconnect(),
            cancelOnError: true,
          );
    } catch (_) {
      _availability?.markUnreachable();
      _scheduleReconnect();
    }
  }

  void _onAvailabilityChanged() {
    if (_disposed) return;
    if (_availability?.isUnreachable == true) {
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      unawaited(_closeSocket());
      _onStatus?.call(false);
      return;
    }
    if (_path != null && _onEvent != null) {
      unawaited(_open());
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _onStatus?.call(false);
    if (_availability?.isUnreachable == true) return;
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
    _availability?.removeListener(_onAvailabilityChanged);
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocket();
  }
}
