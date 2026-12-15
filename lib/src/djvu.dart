import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';
import 'probe_data.dart';

const _form = 0x464f524d;
const _djvu = 0x444a5655;
const _djvm = 0x444a564d;
const _dirm = 0x4449524d;
const _info = 0x494e464f;

bool hasDjVuSignature(ByteData data) =>
    data.lengthInBytes >= 8 &&
    data.getUint32(0) == 0x41542654 && // AT&T
    data.getUint32(4) == _form;

ImageInfo probeDjVu(ProbeData data) {
  const formatOnly = ImageInfo(ImageFormat.djvu);
  if (data.lengthInBytes < 16) return formatOnly;
  final formEnd = 12 + data.getUint32(8);
  final type = data.getUint32(12);
  if (type == _djvu) {
    final (width, height) = _readInfo(data, 16, formEnd);
    return ImageInfo(ImageFormat.djvu,
        width: width, height: height, frameCount: 1);
  }
  if (type != _djvm) return formatOnly;

  var bundled = false;
  var pages = 0;
  int? width;
  int? height;
  for (final (id, start, end) in _chunks(data, 16, formEnd)) {
    if (id == _dirm) {
      bundled = start < end &&
          start < data.lengthInBytes &&
          (data.getUint8(start) & 0x80) != 0;
    } else if (id == _form &&
        start + 4 <= data.lengthInBytes &&
        data.getUint32(start) == _djvu) {
      // Directory entries also include dictionaries and thumbnails.
      pages++;
      if (width == null) {
        (width, height) = _readInfo(data, start + 4, end);
      }
    }
  }
  final complete = formEnd <= data.lengthInBytes;
  return ImageInfo(
    ImageFormat.djvu,
    width: width,
    height: height,
    frameCount: bundled && complete ? positiveInt32(pages) : null,
  );
}

(int?, int?) _readInfo(ProbeData data, int start, int end) {
  for (final (id, offset, chunkEnd) in _chunks(data, start, end)) {
    if (id != _info || chunkEnd - offset < 4) continue;
    if (offset + 4 > data.lengthInBytes) break;
    return (
      positiveInt32(data.getUint16(offset)),
      positiveInt32(data.getUint16(offset + 2)),
    );
  }
  return (null, null);
}

// Yield the declared payload bounds so a truncated document can still
// report dimensions from an available INFO header.
Iterable<(int, int, int)> _chunks(ProbeData data, int offset, int end) sync* {
  while (offset + 8 <= end && offset + 8 <= data.lengthInBytes) {
    final id = data.getUint32(offset);
    final size = data.getUint32(offset + 4);
    final start = offset + 8;
    yield (id, start, start + size);
    if (size == 0) break;
    offset = start + size + (size & 1); // IFF pads odd payloads to even length.
  }
}
