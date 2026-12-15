import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

import 'fixtures/reference.dart';

Future<void> main() async {
  for (final sample in referenceCases) {
    final (name, encoded, detected, format, width, height, depth, frames) =
        sample;
    final bytes = base64Decode(encoded);
    final signature = await ImageProbe.detectFormatStream(_chunks(bytes));
    final info = await ImageProbe.probeStream(_chunks(bytes));
    final actual = (
      signature.name,
      info.format.name,
      info.width,
      info.height,
      info.bitDepth,
      info.frameCount
    );
    final expected = (detected, format, width, height, depth, frames);
    if (actual != expected) {
      throw StateError('$name stream: expected $expected, got $actual');
    }
  }
  await _checkEarlyCancellation();
  await _checkError(ImageProbe.probeStream);
  await _checkError(ImageProbe.detectFormatStream);
  if (!const bool.fromEnvironment('dart.library.io')) {
    await _checkWebFileErrors();
  }
  print('${referenceCases.length} stream cases passed.');
}

// Reuse one array to exercise producers that overwrite a chunk after delivery.
Stream<List<int>> _chunks(Uint8List bytes) async* {
  final buffer = Uint8List(7);
  yield const [];
  for (var offset = 0; offset < bytes.length; offset += buffer.length) {
    final count = (bytes.length - offset).clamp(0, buffer.length);
    buffer.setRange(0, count, bytes, offset);
    yield Uint8List.sublistView(buffer, 0, count);
  }
}

Future<void> _checkEarlyCancellation() async {
  var cancelled = false;
  final controller = StreamController<List<int>>(onCancel: () {
    cancelled = true;
  });
  final detection = ImageProbe.detectFormatStream(controller.stream);
  controller.add(Uint8List(128));
  controller.add([0x44, 0x49, 0x43, 0x4d, 1, 2, 3]);
  final format = await detection.timeout(const Duration(seconds: 5));
  if (format != ImageFormat.dicom || !cancelled) {
    throw StateError('Expected detection to stop at the DICOM signature');
  }
  await controller.close();
}

Future<void> _checkError(
    Future<Object> Function(Stream<List<int>>) read) async {
  final error = StateError('Read failure');
  final controller = StreamController<List<int>>();
  final result = read(controller.stream);
  controller.add([0xff, 0xd8, 0xff]);
  controller.addError(error);
  try {
    await result;
    throw StateError('Expected a stream error');
  } catch (caught) {
    if (!identical(caught, error)) rethrow;
  } finally {
    await controller.close();
  }
}

Future<void> _checkWebFileErrors() async {
  for (final read in [ImageProbe.probeFile, ImageProbe.probeFileSync]) {
    try {
      await read('unavailable.png');
      throw StateError('Expected an unsupported file operation');
    } on UnsupportedError {
      // File paths require dart:io.
    }
  }
}
