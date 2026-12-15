import 'dart:math' show min;
import 'dart:typed_data';

// DICOM has the longest signature, including its 128-byte preamble.
const signatureBytes = 132;

/// Random access shared by in-memory parsers and seekable files. A subview
/// keeps the same read window even when its payload spans the entire file.
final class ProbeData {
  ProbeData.bytes(Uint8List bytes)
      : this._(_Window(ByteData.sublistView(bytes), null), 0, bytes.length);

  ProbeData.seekable(int length, ByteData Function(int) readWindow)
      : this._(_Window(ByteData(0), readWindow), 0, length);

  ProbeData._(this._window, this._base, this.lengthInBytes);

  final _Window _window;
  final int _base;
  final int lengthInBytes;

  ProbeData subview(int start, [int? end]) {
    final limit = RangeError.checkValidRange(start, end, lengthInBytes);
    return ProbeData._(_window, _base + start, limit - start);
  }

  int _locate(int offset, int size) {
    RangeError.checkValidRange(offset, offset + size, lengthInBytes);
    final absolute = _base + offset;
    final local = absolute - _window.start;
    if (local >= 0 && local + size <= _window.data.lengthInBytes) return local;
    _window.data = _window.read!(absolute);
    _window.start = absolute;
    return 0;
  }

  ByteData get header {
    final length = min(signatureBytes, lengthInBytes);
    final start = _locate(0, length);
    return ByteData.sublistView(_window.data, start, start + length);
  }

  int getUint8(int offset) {
    final local = _locate(offset, 1);
    return _window.data.getUint8(local);
  }

  int getUint16(int offset, [Endian order = Endian.big]) {
    final local = _locate(offset, 2);
    return _window.data.getUint16(local, order);
  }

  int getUint32(int offset, [Endian order = Endian.big]) {
    final local = _locate(offset, 4);
    return _window.data.getUint32(local, order);
  }

  String ascii(int offset, int length) {
    final local = _locate(offset, length);
    return String.fromCharCodes(
        Uint8List.sublistView(_window.data, local, local + length));
  }
}

final class _Window {
  _Window(this.data, this.read);

  ByteData data;
  final ByteData Function(int)? read;
  int start = 0;
}
