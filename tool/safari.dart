import 'dart:async';
import 'dart:convert';
import 'dart:io';

// SafariDriver implements the W3C WebDriver session and navigation endpoints.
// The page reports its own result over HTTP, just as it does in Firefox.
Future<void> runSafari(String url, Future<void> Function() serve) async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  final driver = await Process.start('safaridriver', ['--port', '$port'],
      mode: ProcessStartMode.inheritStdio);
  final client = HttpClient()..findProxy = (_) => 'DIRECT';

  Future<dynamic> command(String method, String path, [Object? body]) async {
    final request = await client.open(method, '127.0.0.1', port, path);
    if (body != null) {
      final bytes = utf8.encode(jsonEncode(body));
      request.headers.contentType = ContentType.json;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close();
    final text = await utf8.decoder.bind(response).join();
    if (response.statusCode != 200) {
      throw StateError('SafariDriver $method $path: $text');
    }
    return jsonDecode(text)['value'];
  }

  Future<void> check() async {
    // Wait for the driver's listener before creating the single Safari session.
    for (var attempt = 0;; attempt++) {
      try {
        await command('GET', '/status');
        break;
      } on SocketException {
        if (attempt >= 100) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    final session = await command('POST', '/session', {
      'capabilities': {
        'alwaysMatch': {'browserName': 'safari'},
        'firstMatch': [<String, Object>{}],
      }
    });
    final path = '/session/${session['sessionId']}';
    try {
      final capabilities = session['capabilities'];
      if (capabilities['browserName'].toString().toLowerCase() != 'safari') {
        throw StateError('Expected Safari, got $capabilities');
      }
      print('Safari ${capabilities['browserVersion']}');
      await Future.wait<void>([
        serve(),
        command('POST', '$path/url', {'url': url}).then<void>((_) {}),
      ], eagerError: true)
          .timeout(const Duration(minutes: 2));
    } finally {
      await command('DELETE', path).timeout(const Duration(seconds: 10));
    }
  }

  try {
    await Future.any<void>([
      check(),
      driver.exitCode.then((code) =>
          throw StateError('SafariDriver exited early with code $code')),
    ]).timeout(const Duration(minutes: 3));
  } finally {
    client.close(force: true);
    driver.kill();
    await driver.exitCode.timeout(const Duration(seconds: 5), onTimeout: () {
      driver.kill(ProcessSignal.sigkill);
      return driver.exitCode;
    });
  }
}
