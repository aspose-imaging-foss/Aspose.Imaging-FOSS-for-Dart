import 'probe_data.dart';

Future<T> readFile<T>(String path, T Function(ProbeData) parse) async =>
    readFileSync(path, parse);

T readFileSync<T>(String path, T Function(ProbeData) parse) =>
    throw UnsupportedError(
        'File paths require dart:io. Use bytes or a stream on the web.');
