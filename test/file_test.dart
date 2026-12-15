import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

import 'fixtures/reference.dart';

Future<void> main() async {
  final directory = await Directory.systemTemp.createTemp('imaging-dart-');
  try {
    final file = File.fromUri(directory.uri.resolve('probe.bin'));
    await _checkMissingFile(file);
    for (final sample in referenceCases) {
      final (name, encoded, _, format, width, height, depth, frames) = sample;
      file.writeAsBytesSync(base64Decode(encoded));
      final expected = (format, width, height, depth, frames);
      for (final info in [
        ImageProbe.probeFileSync(file.path),
        await ImageProbe.probeFile(file.path),
      ]) {
        final actual = (
          info.format.name,
          info.width,
          info.height,
          info.bitDepth,
          info.frameCount
        );
        if (actual != expected) {
          throw StateError('$name file: expected $expected, got $actual');
        }
      }
    }
    await _checkWindowBoundary(file);
    await _checkSparseFile(file);
    print(
        '${referenceCases.length} synchronous and asynchronous file cases passed.');
  } finally {
    await directory.delete(recursive: true);
  }
}

Future<void> _checkMissingFile(File file) async {
  for (final read in [ImageProbe.probeFile, ImageProbe.probeFileSync]) {
    try {
      await read(file.path);
      throw StateError('Expected an error for a missing file');
    } on FileSystemException {
      // Preserve the file system error on both entry points.
    }
  }
}

Future<void> _checkWindowBoundary(File file) async {
  // Place the two-byte SOF length across the 4096-byte read boundary.
  final bytes = Uint8List(4102);
  bytes.setAll(0, [0xff, 0xd8, 0xff, 0xe0, 0x0f, 0xf9]);
  bytes.setAll(4093, [0xff, 0xc0, 0, 7, 8, 0, 17, 0, 23]);
  await file.writeAsBytes(bytes);
  final info = await ImageProbe.probeFile(file.path);
  if (info.width != 23 || info.height != 17 || info.bitDepth != 8) {
    throw StateError('Failed to read a JPEG marker across a window boundary');
  }
}

Future<void> _checkSparseFile(File file) async {
  // A large mdat precedes meta. Only the headers and the tail should be read.
  final sample = referenceCases.firstWhere((item) => item.$1 == 'avif');
  final bytes = base64Decode(sample.$2);
  const size = 64 * 1024 * 1024;
  final handle = file.openSync(mode: FileMode.write);
  try {
    handle.writeFromSync(bytes, 0, 16);
    handle.writeFromSync([4, 0, 0, 0, 0x6d, 0x64, 0x61, 0x74]);
    handle.setPositionSync(16 + size);
    handle.writeFromSync(bytes, 16);
  } finally {
    handle.closeSync();
  }
  final results = await Future.wait([
    ImageProbe.probeFile(file.path),
    ImageProbe.probeFile(file.path),
  ]);
  for (final info in [ImageProbe.probeFileSync(file.path), ...results]) {
    if (info.format != ImageFormat.avif ||
        info.width != sample.$5 ||
        info.height != sample.$6) {
      throw StateError('Failed to locate AVIF metadata after mdat');
    }
  }
}
