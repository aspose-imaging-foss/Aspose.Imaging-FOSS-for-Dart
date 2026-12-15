import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';
import 'probe_data.dart';

const _littleEndianSignature = 0x49492a00;
const _bigEndianSignature = 0x4d4d002a;
const _maxDirectories = 65536;
const _entrySize = 12;

bool hasTiffSignature(ByteData data) {
  if (data.lengthInBytes < 4) return false;
  final signature = data.getUint32(0);
  return signature == _littleEndianSignature ||
      signature == _bigEndianSignature;
}

ImageInfo probeTiff(ProbeData data) {
  final order =
      data.getUint32(0) == _littleEndianSignature ? Endian.little : Endian.big;
  final end = data.lengthInBytes;
  final visited = <int>{};
  var directory = _firstDirectory(data, order);
  int? width;
  int? height;
  int? bitDepth;

  // A page counts once its directory's entry count can be read.
  while (directory != 0 &&
      directory + 2 <= end &&
      visited.length < _maxDirectories &&
      visited.add(directory)) {
    final count = data.getUint16(directory, order);
    final entries = directory + 2;
    final nextPointer = entries + count * _entrySize;

    // Later pages contribute only to the count. Skip their entire entry table.
    if (visited.length == 1) {
      for (var entry = entries; entry < nextPointer; entry += _entrySize) {
        if (entry + _entrySize > end) break;
        switch (data.getUint16(entry, order)) {
          case 256:
            width = _firstValue(data, entry, order);
          case 257:
            height = _firstValue(data, entry, order);
          case 258:
            bitDepth = _firstValue(data, entry, order);
        }
      }
    }

    if (nextPointer + 4 > end) break;
    directory = data.getUint32(nextPointer, order);
  }

  return ImageInfo(
    ImageFormat.tiff,
    width: width,
    height: height,
    bitDepth: bitDepth,
    frameCount: positiveInt32(visited.length),
  );
}

int _firstDirectory(ProbeData data, Endian order) {
  if (data.lengthInBytes >= 8) return data.getUint32(4, order);
  // The reference zero-fills missing bytes of a truncated header offset.
  final offset = ByteData(4);
  for (var i = 4; i < data.lengthInBytes; i++) {
    offset.setUint8(i - 4, data.getUint8(i));
  }
  return offset.getUint32(0, order);
}

int? _firstValue(ProbeData data, int entry, Endian order) {
  final type = data.getUint16(entry + 2, order);
  final count = data.getUint32(entry + 4, order);
  if (count == 0 || (type != 3 && type != 4)) return null;
  final size = type == 3 ? 2 : 4; // SHORT or LONG

  // Values that fit in four bytes start at the entry's value field.
  // For larger arrays, follow the offset and read only the first sample.
  var offset = entry + 8;
  if (count * size > 4) {
    offset = data.getUint32(offset, order);
    if (offset + size > data.lengthInBytes) return null;
  }
  final value =
      size == 2 ? data.getUint16(offset, order) : data.getUint32(offset, order);
  return positiveInt32(value);
}
