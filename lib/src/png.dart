import 'dart:typed_data';

import 'image_info.dart';

const _signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
const _ihdr = 0x49484452;
const _idat = 0x49444154;
const _iend = 0x49454e44;
const _actl = 0x6163544c;

bool hasPngSignature(Uint8List bytes) {
  if (bytes.length < _signature.length) return false;
  for (var i = 0; i < _signature.length; i++) {
    if (bytes[i] != _signature[i]) return false;
  }
  return true;
}

int? _positiveInt32(int value) =>
    value > 0 && value <= 0x7fffffff ? value : null;

ImageInfo probePng(ByteData data) {
  if (data.lengthInBytes < 25 ||
      data.getUint32(8) != 13 ||
      data.getUint32(12) != _ihdr) {
    return const ImageInfo(ImageFormat.png);
  }
  return ImageInfo(ImageFormat.png,
      width: _positiveInt32(data.getUint32(16)),
      height: _positiveInt32(data.getUint32(20)),
      bitDepth: _positiveInt32(data.getUint8(24)),
      frameCount: _frameCount(data));
}

int? _frameCount(ByteData data) {
  var offset = 33; // First chunk after IHDR and its CRC.
  while (offset + 8 <= data.lengthInBytes) {
    final length = data.getUint32(offset);
    final type = data.getUint32(offset + 4);
    if (type == _idat) return 1;
    if (type == _iend || length + 12 > data.lengthInBytes - offset) return null;
    if (type == _actl) {
      return length == 8 ? _positiveInt32(data.getUint32(offset + 8)) : null;
    }
    offset += 12 + length;
  }
  return null;
}
