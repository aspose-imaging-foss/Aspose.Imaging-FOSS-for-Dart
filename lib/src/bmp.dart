import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

const _coreHeaderSize = 12;

bool hasBmpSignature(ByteData data) {
  if (data.lengthInBytes < 18 || data.getUint16(0) != 0x424d) return false;
  // "BM" also occurs in text. Check the declared OS/2 or Windows DIB size.
  final size = data.getUint32(14, Endian.little);
  return size == _coreHeaderSize ||
      (size >= 16 && size <= 64) ||
      size == 108 ||
      size == 124;
}

ImageInfo probeBmp(ByteData data) {
  if (data.getUint32(14, Endian.little) == _coreHeaderSize) {
    if (data.lengthInBytes < 26) return const ImageInfo(ImageFormat.bmp);
    return ImageInfo(
      ImageFormat.bmp,
      width: positiveInt32(data.getUint16(18, Endian.little)),
      height: positiveInt32(data.getUint16(20, Endian.little)),
      bitDepth: positiveInt32(data.getUint16(24, Endian.little)),
      frameCount: 1,
    );
  }

  if (data.lengthInBytes < 30) return const ImageInfo(ImageFormat.bmp);
  // Top-down bitmaps store the height as a negative signed integer.
  return ImageInfo(
    ImageFormat.bmp,
    width: positiveInt32(data.getInt32(18, Endian.little)),
    height: positiveInt32(data.getInt32(22, Endian.little).abs()),
    bitDepth: positiveInt32(data.getUint16(28, Endian.little)),
    frameCount: 1,
  );
}
