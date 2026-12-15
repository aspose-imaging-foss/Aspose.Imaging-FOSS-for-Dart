import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

const _implicitLittle = '1.2.840.10008.1.2';
const _explicitBig = '1.2.840.10008.1.2.2';
const _maxElements = 100000;
const _maxUidLength = 64;

// Explicit VR codes with two reserved bytes followed by a 32-bit length.
const _longVrs = {
  0x4f42, // OB
  0x4f57, // OW
  0x4f46, // OF
  0x4f44, // OD
  0x4f4c, // OL
  0x5351, // SQ
  0x5543, // UC
  0x5552, // UR
  0x5554, // UT
  0x554e, // UN
};

bool hasDicomSignature(ByteData data) =>
    data.lengthInBytes >= 132 && data.getUint32(128) == 0x4449434d; // DICM

ImageInfo probeDicom(ByteData data) {
  final meta = _readFileMeta(data);
  if (meta == null) return const ImageInfo(ImageFormat.dicom);

  final implicitVr = meta.syntax == _implicitLittle;
  final order = meta.syntax == _explicitBig ? Endian.big : Endian.little;
  var offset = meta.offset;
  int? rows;
  int? columns;
  int? bitsAllocated;

  for (var i = 0; i < _maxElements && offset + 8 <= data.lengthInBytes; i++) {
    final group = data.getUint16(offset, order);
    final element = data.getUint16(offset + 2, order);
    if (group == 0x7fe0 && element == 0x0010) break; // Pixel Data

    final value = _valueRange(data, offset, order, implicitVr: implicitVr);
    if (value == null) break;
    offset = value.end;
    if (group != 0x0028 || value.end - value.start != 2) continue;

    switch (element) {
      case 0x0010:
        rows = data.getUint16(value.start, order);
      case 0x0011:
        columns = data.getUint16(value.start, order);
      case 0x0100:
        bitsAllocated = data.getUint16(value.start, order);
    }
    if (rows != null && columns != null && bitsAllocated != null) break;
  }

  return ImageInfo(
    ImageFormat.dicom,
    width: positiveInt32(columns ?? 0),
    height: positiveInt32(rows ?? 0),
    bitDepth: positiveInt32(bitsAllocated ?? 0),
  );
}

// Group 0002 always uses Explicit VR Little Endian. Leave the first data set
// tag for the caller to read using the transfer syntax declared here.
({int offset, String? syntax})? _readFileMeta(ByteData data) {
  var offset = 132;
  String? syntax;
  while (offset + 8 <= data.lengthInBytes) {
    if (data.getUint16(offset, Endian.little) != 0x0002) {
      return (offset: offset, syntax: syntax);
    }
    final value = _valueRange(data, offset, Endian.little, implicitVr: false);
    if (value == null) return null;
    if (data.getUint16(offset + 2, Endian.little) == 0x0010) {
      if (value.end - value.start > _maxUidLength) return null;
      var end = value.end;
      while (end > value.start) {
        final last = data.getUint8(end - 1);
        if (last != 0 && last != 0x20) break;
        end--;
      }
      syntax =
          String.fromCharCodes(Uint8List.sublistView(data, value.start, end));
    }
    offset = value.end;
  }
  return null;
}

// Callers have checked the eight-byte minimum header. Skip defined-length
// values in place and stop at an undefined length or a truncated element.
({int start, int end})? _valueRange(
  ByteData data,
  int offset,
  Endian order, {
  required bool implicitVr,
}) {
  var start = offset + 8;
  final int length;
  if (implicitVr) {
    length = data.getUint32(offset + 4, order);
  } else if (_longVrs.contains(data.getUint16(offset + 4))) {
    start += 4;
    if (start > data.lengthInBytes) return null;
    length = data.getUint32(offset + 8, order);
  } else {
    length = data.getUint16(offset + 6, order);
  }
  if (length == 0xffffffff || length > data.lengthInBytes - start) return null;
  return (start: start, end: start + length);
}
