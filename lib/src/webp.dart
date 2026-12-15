import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';
import 'probe_data.dart';

const _riff = 0x52494646;
const _webp = 0x57454250;
const _vp8 = 0x56503820;
const _vp8l = 0x5650384c;
const _vp8x = 0x56503858;
const _anim = 0x414e494d;
const _anmf = 0x414e4d46;

bool hasWebPSignature(ByteData data) =>
    data.lengthInBytes >= 12 &&
    data.getUint32(0) == _riff &&
    data.getUint32(8) == _webp;

ImageInfo probeWebP(ProbeData data) {
  const formatOnly = ImageInfo(ImageFormat.webp);
  if (data.lengthInBytes < 16) return formatOnly;

  final int width;
  final int height;
  int? frames = 1;
  switch (data.getUint32(12)) {
    case _vp8:
      if (data.lengthInBytes < 30 ||
          data.getUint16(23) != 0x9d01 ||
          data.getUint8(25) != 0x2a) {
        return formatOnly;
      }
      // The upper two bits of each dimension are scale factors.
      width = data.getUint16(26, Endian.little) & 0x3fff;
      height = data.getUint16(28, Endian.little) & 0x3fff;
    case _vp8l:
      if (data.lengthInBytes < 25 || data.getUint8(20) != 0x2f) {
        return formatOnly;
      }
      final packed = data.getUint32(21, Endian.little);
      width = (packed & 0x3fff) + 1;
      height = ((packed >> 14) & 0x3fff) + 1;
    case _vp8x:
      if (data.lengthInBytes < 30) return formatOnly;
      width = _uint24LE(data, 24) + 1;
      height = _uint24LE(data, 27) + 1;
      if ((data.getUint8(20) & 0x02) != 0) {
        frames = _countAnimationFrames(data);
      }
    default:
      return formatOnly;
  }
  return ImageInfo(
    ImageFormat.webp,
    width: positiveInt32(width),
    height: positiveInt32(height),
    frameCount: frames,
  );
}

int _uint24LE(ProbeData data, int offset) =>
    data.getUint16(offset, Endian.little) | (data.getUint8(offset + 2) << 16);

// RIFF sizes exclude the padding byte after an odd-sized payload.
int _paddedSize(int size) => size + (size & 1);

int? _countAnimationFrames(ProbeData data) {
  final end = 8 + data.getUint32(4, Endian.little);
  final headerSize = data.getUint32(16, Endian.little);
  var offset = 20 + _paddedSize(headerSize);
  if (headerSize < 10 || offset > end || end > data.lengthInBytes) return null;

  var hasAnimationHeader = false;
  var frames = 0;
  while (offset < end) {
    if (end - offset < 8) return null;
    final type = data.getUint32(offset);
    final size = data.getUint32(offset + 4, Endian.little);
    offset += 8 + _paddedSize(size);
    if (offset > end) return null;

    if (type == _anim) {
      if (hasAnimationHeader || size != 6) return null;
      hasAnimationHeader = true;
    } else if (type == _anmf) {
      // A frame needs a 16-byte descriptor and at least one subchunk header.
      if (!hasAnimationHeader || size < 24) return null;
      frames++;
    }
  }
  return positiveInt32(frames);
}
