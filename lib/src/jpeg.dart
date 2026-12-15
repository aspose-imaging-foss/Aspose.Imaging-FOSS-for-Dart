import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';
import 'probe_data.dart';

bool hasJpegSignature(ByteData data) =>
    data.lengthInBytes >= 3 &&
    data.getUint16(0) == 0xffd8 &&
    data.getUint8(2) == 0xff;

bool _isStartOfFrame(int marker) =>
    marker >= 0xc0 &&
    marker <= 0xcf &&
    marker != 0xc4 && // Huffman table
    marker != 0xc8 && // JPEG extension
    marker != 0xcc; // Arithmetic coding table

ImageInfo probeJpeg(ProbeData data) {
  final end = data.lengthInBytes;
  var offset = 2; // Past the start-of-image marker.
  while (offset < end) {
    // Find the marker prefix and consume any additional fill bytes.
    while (offset < end && data.getUint8(offset) != 0xff) {
      offset++;
    }
    while (offset < end && data.getUint8(offset) == 0xff) {
      offset++;
    }
    if (offset == end) break;

    final marker = data.getUint8(offset++);
    if (marker == 0x01 || (marker >= 0xd0 && marker <= 0xd9)) continue;
    if (marker == 0xda || offset + 2 > end) break; // Stop at scan data.

    // A segment length includes the two bytes of the length field itself.
    final length = data.getUint16(offset);
    if (length < 2) break;
    if (_isStartOfFrame(marker)) {
      // The reference reads five SOF bytes even if the declared length is short.
      if (offset + 7 > end) break;
      return ImageInfo(
        ImageFormat.jpeg,
        width: positiveInt32(data.getUint16(offset + 5)),
        height: positiveInt32(data.getUint16(offset + 3)),
        bitDepth: positiveInt32(data.getUint8(offset + 2)),
        frameCount: 1,
      );
    }
    offset += length;
  }
  return const ImageInfo(ImageFormat.jpeg);
}
