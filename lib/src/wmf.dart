import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

const _placeableKey = 0x9ac6cdd7;

// Accept the little-endian key and the byte order used by the C# fixtures.
bool _isPlaceable(ByteData data) =>
    data.getUint32(0, Endian.little) == _placeableKey ||
    data.getUint32(0, Endian.big) == _placeableKey;

bool hasWmfSignature(ByteData data) {
  if (data.lengthInBytes < 6) return false;
  if (_isPlaceable(data)) return true;

  final type = data.getUint16(0, Endian.little);
  final headerSize = data.getUint16(2, Endian.little);
  final version = data.getUint16(4, Endian.little);
  return (type == 1 || type == 2) &&
      headerSize == 9 &&
      (version == 0x0100 || version == 0x0300);
}

ImageInfo probeWmf(ByteData data) {
  const formatOnly = ImageInfo(ImageFormat.wmf);
  if (data.lengthInBytes < 16 || !_isPlaceable(data)) return formatOnly;
  final unitsPerInch = data.getUint16(14, Endian.little);
  if (unitsPerInch == 0) return formatOnly;

  final left = data.getInt16(6, Endian.little);
  final top = data.getInt16(8, Endian.little);
  final right = data.getInt16(10, Endian.little);
  final bottom = data.getInt16(12, Endian.little);
  // A flipped axis reverses the corners. Convert the span to pixels at 96 DPI.
  return ImageInfo(
    ImageFormat.wmf,
    width: positiveInt32((right - left).abs() * 96 ~/ unitsPerInch),
    height: positiveInt32((bottom - top).abs() * 96 ~/ unitsPerInch),
    frameCount: 1,
  );
}
