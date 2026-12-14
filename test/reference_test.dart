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
  print('$checked C# cases passed with byte arrays and offset views; '
      '${referenceCases.length - checked} cases reserved for later formats.');
}
