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
    ImageFormat.emf,
    ImageFormat.wmf,
    ImageFormat.dicom,
    ImageFormat.djvu,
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
  _checkPlaceableWmf();
  _checkDicomElementLimit();
  print('$checked C# cases passed with byte arrays and offset views; '
      '${referenceCases.length - checked} cases reserved for later formats.');
}

void _checkDicomElementLimit() {
  // Empty eight-byte elements put Rows at position 100000 and Columns just
  // beyond the reference parser's limit.
  const last = 132 + 99999 * 8;
  final data = ByteData(last + 20);
  data.setUint32(128, 0x4449434d);
  for (var offset = last; offset <= last + 10; offset += 10) {
    data.setUint16(offset, 0x0028, Endian.little);
    data.setUint16(offset + 2, offset == last ? 0x0010 : 0x0011, Endian.little);
    data.setUint16(offset + 4, 0x5553); // US
    data.setUint16(offset + 6, 2, Endian.little);
    data.setUint16(offset + 8, 512, Endian.little);
  }
  final info = ImageProbe.probe(Uint8List.sublistView(data));
  if (info.height != 512 || info.width != null) {
    throw StateError('Expected DICOM parsing to stop after 100000 elements');
  }
}

void _checkPlaceableWmf() {
  // LibreOffice writes the placeable key in little-endian order. The C#
  // reference only recognizes the reversed key, so verify this header separately.
  final header = base64Decode('183GmgAAAAAAAM0VDQvsCQAAAAA9QA==');
  for (var length = 0; length <= header.length; length++) {
    final bytes = Uint8List.sublistView(header, 0, length);
    final info = ImageProbe.probe(bytes);
    final format = length < 6 ? ImageFormat.unknown : ImageFormat.wmf;
    final dimensions = (info.width, info.height, info.frameCount);
    final expected = length < 16 ? (null, null, null) : (210, 106, 1);
    if (ImageProbe.detectFormat(bytes) != format ||
        info.format != format ||
        dimensions != expected ||
        info.bitDepth != null) {
      throw StateError('Unexpected placeable WMF result at length $length');
    }
  }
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
