import 'dart:convert';
import 'dart:typed_data';

import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

import 'fixtures/reference.dart';

void main() {
  const implemented = {
    ImageFormat.unknown,
    ImageFormat.png,
    ImageFormat.jpeg,
    ImageFormat.gif,
    ImageFormat.bmp,
    ImageFormat.webp,
    ImageFormat.ico,
    ImageFormat.tiff,
    ImageFormat.psd,
  };
  final covered = <ImageFormat>{};
  var checked = 0;
  for (final sample in referenceCases) {
    final (name, base64, detected, format, width, height, depth, frames) =
        sample;
    final expectedFormat = ImageFormat.values.byName(format);
    covered.add(expectedFormat);
    if (!implemented.contains(expectedFormat)) continue;
    final bytes = base64Decode(base64);
    final backing = Uint8List(bytes.length + 9)
      ..fillRange(0, bytes.length + 9, 255);
    backing.setRange(3, 3 + bytes.length, bytes);
    final view = Uint8List.sublistView(backing, 3, 3 + bytes.length);
    for (final input in [bytes, view]) {
      final info = ImageProbe.probe(input);
      final actual = (
        ImageProbe.detectFormat(input).name,
        info.format.name,
        info.width,
        info.height,
        info.bitDepth,
        info.frameCount
      );
      final expected = (detected, format, width, height, depth, frames);
      if (actual != expected) {
        throw StateError(
            '$name at offset ${input.offsetInBytes}: expected $expected, got $actual');
      }
    }
    checked++;
  }
  if (!covered.containsAll(ImageFormat.values)) {
    throw StateError(
        'Missing C# fixtures for ${ImageFormat.values.toSet().difference(covered)}');
  }
  _checkTiffDirectoryLimit();
  print('$checked C# cases passed with byte arrays and offset views; '
      '${referenceCases.length - checked} cases reserved for later formats.');
}

void _checkTiffDirectoryLimit() {
  // Match TiffWithMaximalIfdChain without embedding a megabyte of fixture data.
  // Each directory starts four bytes later, so the large entry tables overlap.
  const directories = 65537;
  const pointerOffset = 2 + 65535 * 12;
  final data = ByteData(8 + directories * 4 + pointerOffset);
  data.setUint32(0, 0x49492a00);
  data.setUint32(4, 8, Endian.little);
  for (var i = 0; i < directories; i++) {
    final offset = 8 + i * 4;
    data.setUint16(offset, 65535, Endian.little);
    final next = i + 1 == directories ? 0 : offset + 4;
    data.setUint32(offset + pointerOffset, next, Endian.little);
  }
  final info = ImageProbe.probe(Uint8List.sublistView(data));
  if (info.frameCount != 65536) {
    throw StateError(
        'Expected TIFF directory limit of 65536, got ${info.frameCount}');
  }
}
