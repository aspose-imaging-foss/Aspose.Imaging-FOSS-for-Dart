import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'safari.dart';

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

Future<void> _firefox(Directory profile, HttpServer server) async {
  final origin = 'http://127.0.0.1:${server.port}';
  final executable = Platform.environment['FIREFOX_BIN'] ?? 'firefox';
  final browser = await Process.start(executable,
      ['--headless', '-no-remote', '-profile', profile.path, '$origin/'],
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

// Chrome can return the rendered test result and exit on its own.
Future<void> _chrome(Directory profile) async {
  final page = await File('tool/browser.html').copy('build/full/browser.html');
  final executable =
      Platform.environment['CHROME_BIN'] ?? 'google-chrome-stable';
  final result = await Process.run(executable, [
    '--headless',
    '--disable-gpu',
    '--no-first-run',
    '--disable-background-networking',
    '--user-data-dir=${profile.path}',
    '--virtual-time-budget=30000',
    '--dump-dom',
    page.absolute.uri.toString(),
  ]);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0 ||
      !result.stdout.toString().contains('data-status="passed"')) {
    throw StateError('Chrome checks failed (exit code ${result.exitCode})');
  }
}

Future<void> main(List<String> args) async {
  if (args.length != 1 ||
      !const ['chrome', 'firefox', 'safari'].contains(args.single)) {
    throw ArgumentError('Expected chrome, firefox or safari');
  }
  print('Running browser checks in ${args.single}');
  if (args.single == 'safari') {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final origin = 'http://127.0.0.1:${server.port}';
      await runSafari('$origin/', () => _serve(server, origin));
    } finally {
      await server.close(force: true);
    }
    return;
  }
  final profile =
      await Directory.systemTemp.createTemp('imaging-${args.single}-');
  try {
    if (args.single == 'chrome') {
      await _chrome(profile);
      return;
    }
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      await _firefox(profile, server);
    } finally {
      await server.close(force: true);
    }
  } finally {
    await profile.delete(recursive: true);
  }
}
