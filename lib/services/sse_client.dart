import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'token_store.dart';

/// Minimal Server-Sent Events consumer.
///
/// Connects to a Traefik-fronted SSE endpoint, parses `data:` lines into
/// JSON, and emits each event on the returned stream. Reconnects with
/// exponential backoff on transient errors. The caller closes the
/// subscription to stop the stream.
///
/// Designed for the delivery tracking endpoint which sends
///   data: {"delivery_status": "...", "done": true|false, ...}
///
/// followed by a blank line to terminate each event.
class SseClient {
  final String path;
  final void Function(Map<String, dynamic> event) onEvent;
  final void Function(Object error)? onError;
  final void Function()? onDone;

  /// Stop iterating on this many consecutive transport failures so the
  /// caller can fall back to plain polling. Defaults to 2 per the prompt.
  final int maxConsecutiveFailures;

  http.Client? _client;
  bool _closed = false;
  int _consecutiveFailures = 0;

  SseClient({
    required this.path,
    required this.onEvent,
    this.onError,
    this.onDone,
    this.maxConsecutiveFailures = 2,
  });

  Future<void> start() async {
    while (!_closed) {
      try {
        await _connectOnce();
        _consecutiveFailures = 0;
        // _connectOnce returns when the server closes the stream cleanly
        // (typically after `done: true`). Don't reconnect in that case.
        if (_closed) return;
        return;
      } catch (e) {
        if (_closed) return;
        _consecutiveFailures++;
        onError?.call(e);
        if (_consecutiveFailures >= maxConsecutiveFailures) {
          onDone?.call();
          return;
        }
        // Exponential backoff: 1s, 2s, 4s, capped at 8s.
        final waitMs = (1 << (_consecutiveFailures - 1).clamp(0, 3)) * 1000;
        await Future.delayed(Duration(milliseconds: waitMs));
      }
    }
  }

  Future<void> close() async {
    _closed = true;
    _client?.close();
  }

  Future<void> _connectOnce() async {
    final base = Uri.parse(ApiConfig.baseUrl);
    final uri = Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: path,
    );

    _client = http.Client();
    final req = http.Request('GET', uri)
      ..headers['Accept'] = 'text/event-stream'
      ..headers['Cache-Control'] = 'no-cache';
    final token = TokenStore.access;
    if (token != null && token.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $token';
    }

    final res = await _client!.send(req);
    if (res.statusCode != 200) {
      throw http.ClientException(
        'SSE returned ${res.statusCode}',
        uri,
      );
    }

    final dataBuf = StringBuffer();
    final lines = res.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in lines) {
      if (_closed) break;

      if (line.isEmpty) {
        // event terminator
        if (dataBuf.isEmpty) continue;
        final raw = dataBuf.toString();
        dataBuf.clear();
        Map<String, dynamic>? parsed;
        try {
          parsed = jsonDecode(raw) as Map<String, dynamic>;
        } catch (_) {
          continue; // ignore malformed payload, keep stream alive
        }
        onEvent(parsed);
        if (parsed['done'] == true) {
          await close();
          onDone?.call();
          return;
        }
      } else if (line.startsWith('data:')) {
        if (dataBuf.isNotEmpty) dataBuf.write('\n');
        dataBuf.write(line.substring(5).trimLeft());
      }
      // ignore comment lines (`:`) and other SSE fields we don't need.
    }
  }
}
