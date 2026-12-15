import 'dart:math' show min;
import 'dart:typed_data';

import 'header_values.dart';
import 'image_info.dart';

const _avifBrands = {'avif', 'avis'};
const _heicBrands = {
  'heic',
  'heix',
  'hevc',
  'hevx',
  'heim',
  'heis',
  'hevm',
  'hevs'
};
const _signatureLength =
    132; // The shared signature buffer in ImageProbe for .NET.
const _maxPropertyIndex = 0x7fff;
const _maxAssociationBytes = 1024 * 1024;

typedef _Size = ({int width, int height});

String _fourCC(ByteData data, int offset) =>
    String.fromCharCodes(Uint8List.sublistView(data, offset, offset + 4));

ImageFormat detectHeif(ByteData data) {
  if (data.lengthInBytes < 12 || data.getUint32(4) != 0x66747970) {
    return ImageFormat.unknown; // Missing ftyp box.
  }
  final major = _fourCC(data, 8);
  if (_avifBrands.contains(major)) return ImageFormat.avif;
  if (_heicBrands.contains(major)) return ImageFormat.heic;

  // A generic HEIF major brand can carry AVIF as a compatible brand.
  final size = data.getUint32(0);
  final available = min(data.lengthInBytes, _signatureLength);
  final end = size == 0 ? available : min(size, available);
  for (var offset = 16; offset + 4 <= end; offset += 4) {
    if (_avifBrands.contains(_fourCC(data, offset))) return ImageFormat.avif;
  }
  if (major == 'mif1' || major == 'mif2') return ImageFormat.heic;
  return ImageFormat.unknown;
}

ImageInfo probeHeif(ByteData data, ImageFormat format) {
  final meta = _child(data, 'meta');
  if (meta == null || meta.lengthInBytes < 4) return ImageInfo(format);
  final children =
      ByteData.sublistView(meta, 4); // Skip FullBox version and flags.
  final properties = _child(children, 'iprp');
  if (properties == null) return ImageInfo(format);
  final container = _child(properties, 'ipco');
  if (container == null) return ImageInfo(format);

  final sizes = <int, _Size>{};
  var index = 0;
  for (final (type, payload) in _boxes(container)) {
    // Associations index all properties starting at one, including non-ispe boxes.
    if (++index > _maxPropertyIndex) break;
    if (type != 'ispe' ||
        payload.lengthInBytes < 12 ||
        payload.lengthInBytes > 64) {
      continue;
    }
    sizes[index] = (width: payload.getUint32(4), height: payload.getUint32(8));
  }
  if (sizes.isEmpty) return ImageInfo(format);

  final primary = _primaryId(_child(children, 'pitm'));
  _Size? selected;
  if (primary != null) {
    for (final (type, payload) in _boxes(properties)) {
      if (type != 'ipma') continue;
      selected = _associatedSize(payload, primary, sizes);
      if (selected != null) break;
    }
  }
  selected ??= _largest(sizes.values);
  return ImageInfo(
    format,
    width: positiveInt32(selected.width),
    height: positiveInt32(selected.height),
  );
}

int? _primaryId(ByteData? data) {
  if (data == null || data.lengthInBytes < 6 || data.lengthInBytes > 64) {
    return null;
  }
  if (data.getUint8(0) == 0) return data.getUint16(4);
  return data.lengthInBytes >= 8 ? data.getUint32(4) : null;
}

_Size? _associatedSize(ByteData data, int primary, Map<int, _Size> sizes) {
  final end = data.lengthInBytes;
  if (end < 8 || end > _maxAssociationBytes) return null;
  final idBytes = data.getUint8(0) == 0 ? 2 : 4;
  final wide = (data.getUint8(3) & 1) != 0;
  final entries = data.getUint32(4);
  var offset = 8;
  for (var i = 0; i < entries; i++) {
    if (offset + idBytes + 1 > end) return null;
    final item = idBytes == 2 ? data.getUint16(offset) : data.getUint32(offset);
    offset += idBytes;
    final count = data.getUint8(offset++);
    final next = offset + count * (wide ? 2 : 1);
    if (next > end) return null;
    if (item != primary) {
      offset = next;
      continue;
    }
    while (offset < next) {
      // The high bit marks an essential property and is separate from its index.
      final index = wide
          ? data.getUint16(offset) & _maxPropertyIndex
          : data.getUint8(offset) & 0x7f;
      final size = sizes[index];
      if (size != null) return size;
      offset += wide ? 2 : 1;
    }
    return null;
  }
  return null;
}

_Size _largest(Iterable<_Size> sizes) {
  var largest = sizes.first;
  var maxArea = BigInt.zero;
  for (final size in sizes) {
    // Unsigned 32-bit products must compare exactly on both the VM and the web.
    final area = BigInt.from(size.width) * BigInt.from(size.height);
    if (area >= maxArea) {
      largest = size;
      maxArea = area;
    }
  }
  return largest;
}

ByteData? _child(ByteData parent, String name) {
  for (final (type, payload) in _boxes(parent)) {
    if (type == name) return payload;
  }
  return null;
}

// Each view is limited to its parent, including boxes truncated at end of input.
Iterable<(String, ByteData)> _boxes(ByteData parent) sync* {
  var offset = 0;
  while (offset + 8 <= parent.lengthInBytes) {
    final remaining = parent.lengthInBytes - offset;
    var size = parent.getUint32(offset);
    var header = 8;
    if (size == 1) {
      header = 16;
      if (remaining < header) break;
      final high = parent.getUint32(offset + 8);
      final low = parent.getUint32(offset + 12);
      // Cap oversized unsigned lengths before converting to a native integer.
      final extended = (BigInt.from(high) << 32) | BigInt.from(low);
      size = extended > BigInt.from(remaining) ? remaining : extended.toInt();
    } else if (size == 0 || size > remaining) {
      size = remaining;
    }
    if (size < header) break;
    final type = _fourCC(parent, offset + 4);
    yield (type, ByteData.sublistView(parent, offset + header, offset + size));
    offset += size;
  }
}
