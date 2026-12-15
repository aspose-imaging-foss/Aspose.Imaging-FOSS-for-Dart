import 'dart:async';
import 'dart:convert';
import 'dart:io';

// Serve only the test page and compiled suite on an ephemeral loopback port.
Future<void> _serve(HttpServer server, String origin) async {
  await for (final request in server) {
    final response = request.response;
    switch ((request.method, request.uri.path)) {
      case ('GET', '/'):
        response.headers.contentType = ContentType.html;
        await File('tool/browser.html').openRead().pipe(response);
      case ('GET', '/browser.js'):
        response.headers.contentType = ContentType('text', 'javascript');
        await File('build/full/browser.js').openRead().pipe(response);
      case ('POST', '/result') when request.headers.value('origin') == origin:
        final log = await utf8.decoder.bind(request).join();
        await response.close();
        stdout.write(log);
        if (!log.endsWith('Browser checks passed.\n')) {
          throw StateError('Browser checks failed');
        }
        return;
      default:
        response.statusCode = HttpStatus.notFound;
        await response.close();
    }
  }
}

Future<void> _run(
    String executable, List<String> flags, HttpServer server) async {
  final origin = 'http://127.0.0.1:${server.port}';
  final browser = await Process.start(executable, [...flags, '$origin/'],
      mode: ProcessStartMode.inheritStdio);
  try {
    await Future.any<void>([
      _serve(server, origin),
      browser.exitCode.then((code) =>
          throw StateError('$executable exited early with code $code')),
    ]).timeout(const Duration(minutes: 2));
  } finally {
    browser.kill();
    await browser.exitCode.timeout(const Duration(seconds: 10), onTimeout: () {
      browser.kill(ProcessSignal.sigkill);
      return browser.exitCode;
    });
  }
}

Future<void> main(List<String> args) async {
  if (args.length != 1 || !const ['chrome', 'firefox'].contains(args.single)) {
    throw ArgumentError('Expected chrome or firefox');
  }
  print('Running browser checks in ${args.single}');
  final profile =
      await Directory.systemTemp.createTemp('imaging-${args.single}-');
  try {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      if (args.single == 'firefox') {
        final executable = Platform.environment['FIREFOX_BIN'] ?? 'firefox';
        await _run(executable,
            ['--headless', '-no-remote', '-profile', profile.path], server);
      } else {
        final executable =
            Platform.environment['CHROME_BIN'] ?? 'google-chrome-stable';
        await _run(
            executable,
            [
              '--headless',
              '--disable-gpu',
              '--no-first-run',
              '--disable-background-networking',
              '--user-data-dir=${profile.path}',
            ],
            server);
      }
    } finally {
      await server.close(force: true);
    }
  } finally {
    await profile.delete(recursive: true);
  }
}
