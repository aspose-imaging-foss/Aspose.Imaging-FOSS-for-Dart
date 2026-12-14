import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

bool hasIcoSignature(ByteData data) =>
    data.lengthInBytes >= 4 && data.getUint32(0) == 0x00000100;

ImageInfo probeIco(ByteData data) {
  if (data.lengthInBytes < 14) return const ImageInfo(ImageFormat.ico);
  final count = data.getUint16(4, Endian.little);
  if (count == 0) return const ImageInfo(ImageFormat.ico);

  // Each dimension in the first directory entry encodes 256 as zero.
  final width = data.getUint8(6);
  final height = data.getUint8(7);
  return ImageInfo(
    ImageFormat.ico,
    width: width == 0 ? 256 : width,
    height: height == 0 ? 256 : height,
    bitDepth: positiveInt32(data.getUint16(12, Endian.little)),
    frameCount: count,
  );
}
