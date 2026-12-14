import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

bool hasEmfSignature(ByteData data) =>
    data.lengthInBytes >= 44 &&
    data.getUint32(0, Endian.little) == 1 &&
    data.getUint32(40) == 0x20454d46; // " EMF"

ImageInfo probeEmf(ByteData data) {
  final left = data.getInt32(8, Endian.little);
  final top = data.getInt32(12, Endian.little);
  final right = data.getInt32(16, Endian.little);
  final bottom = data.getInt32(20, Endian.little);

  // The device-space bounds include both corner pixels.
  return ImageInfo(
    ImageFormat.emf,
    width: positiveInt32(right - left + 1),
    height: positiveInt32(bottom - top + 1),
    frameCount: 1,
  );
}
