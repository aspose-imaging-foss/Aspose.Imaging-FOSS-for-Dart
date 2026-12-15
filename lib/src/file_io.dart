import 'dart:io';
import 'dart:isolate';
import 'dart:math' show min;
import 'dart:typed_data';

import 'probe_data.dart';

// Keep seeking, reading and parsing off the caller's event loop.
Future<T> readFile<T>(String path, T Function(ProbeData) parse) =>
    Isolate.run(() => readFileSync(path, parse));

T readFileSync<T>(String path, T Function(ProbeData) parse) {
  final file = File(path).openSync();
  try {
    final length = file.lengthSync();
    final buffer = Uint8List(min(length, 4096));
    ByteData readWindow(int offset) {
      file.setPositionSync(offset);
      final end = min(buffer.length, length - offset);
      var filled = 0;
      while (filled < end) {
        final count = file.readIntoSync(buffer, filled, end);
        if (count == 0) {
          throw FileSystemException('File truncated while reading', path);
        }
        filled += count;
      }
      return ByteData.sublistView(buffer, 0, filled);
    }

    return parse(ProbeData.seekable(length, readWindow));
  } finally {
    file.closeSync();
  }
}
