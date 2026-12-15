import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';
import 'probe_data.dart';

const _ihdr = 0x49484452;
const _idat = 0x49444154;
const _iend = 0x49454e44;
const _actl = 0x6163544c;

bool hasPngSignature(ByteData data) =>
    data.lengthInBytes >= 8 &&
    data.getUint32(0) == 0x89504e47 &&
    data.getUint32(4) == 0x0d0a1a0a;

ImageInfo probePng(ProbeData data) {
  if (data.lengthInBytes < 25 ||
      data.getUint32(8) != 13 ||
      data.getUint32(12) != _ihdr) {
    return const ImageInfo(ImageFormat.png);
  }
  return ImageInfo(ImageFormat.png,
      width: positiveInt32(data.getUint32(16)),
      height: positiveInt32(data.getUint32(20)),
      bitDepth: positiveInt32(data.getUint8(24)),
      frameCount: _frameCount(data));
}

int? _frameCount(ProbeData data) {
  var offset = 33; // First chunk after IHDR and its CRC.
  while (offset + 8 <= data.lengthInBytes) {
    final length = data.getUint32(offset);
    final type = data.getUint32(offset + 4);
    if (type == _idat) return 1;
    if (type == _iend || length + 12 > data.lengthInBytes - offset) return null;
    if (type == _actl) {
      return length == 8 ? positiveInt32(data.getUint32(offset + 8)) : null;
    }
    offset += 12 + length;
  }
  return null;
}
