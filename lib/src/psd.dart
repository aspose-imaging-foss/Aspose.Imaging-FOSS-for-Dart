import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

bool hasPsdSignature(ByteData data) =>
    data.lengthInBytes >= 4 && data.getUint32(0) == 0x38425053; // 8BPS

ImageInfo probePsd(ByteData data) {
  if (data.lengthInBytes < 24) return const ImageInfo(ImageFormat.psd);
  return ImageInfo(
    ImageFormat.psd,
    width: positiveInt32(data.getUint32(18)),
    height: positiveInt32(data.getUint32(14)),
    bitDepth: positiveInt32(data.getUint16(22)),
    frameCount: 1,
  );
}
