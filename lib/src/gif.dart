import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';
import 'probe_data.dart';

bool hasGifSignature(ByteData data) {
  if (data.lengthInBytes < 6 || data.getUint32(0) != 0x47494638) return false;
  final version = data.getUint16(4);
  return version == 0x3761 || version == 0x3961; // GIF87a or GIF89a
}

ImageInfo probeGif(ProbeData data) {
  if (data.lengthInBytes < 13) return const ImageInfo(ImageFormat.gif);
  final firstBlock = 13 + _colorTableSize(data.getUint8(10));
  return ImageInfo(
    ImageFormat.gif,
    width: positiveInt32(data.getUint16(6, Endian.little)),
    height: positiveInt32(data.getUint16(8, Endian.little)),
    frameCount: _countFrames(data, firstBlock),
  );
}

int _colorTableSize(int packed) {
  if ((packed & 0x80) == 0) return 0;
  final colors = 1 << ((packed & 7) + 1);
  return 3 * colors;
}

int? _countFrames(ProbeData data, int offset) {
  final end = data.lengthInBytes;
  var frames = 0;
  while (offset < end) {
    final block = data.getUint8(offset++);
    if (block == 0x2c) {
      // A complete image descriptor counts even if its pixel data is truncated.
      if (offset + 9 > end) break;
      frames++;
      final tableSize = _colorTableSize(data.getUint8(offset + 8));
      offset += 9 + tableSize + 1; // Descriptor, local table, LZW code size.
    } else if (block == 0x21) {
      offset++; // Extension label.
    } else {
      break; // Trailer or unexpected block.
    }

    // Both image data and extensions are sequences of size-prefixed sub-blocks.
    while (offset < end) {
      final size = data.getUint8(offset++);
      if (size == 0) break;
      offset += size;
    }
  }
  return frames == 0 ? null : frames;
}
