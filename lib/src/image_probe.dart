import 'dart:typed_data';

import 'bmp.dart';
import 'ico.dart';
import 'image_info.dart';
import 'png.dart';
import 'psd.dart';

abstract final class ImageProbe {
  /// Identifies the format from its signature within [bytes].
  static ImageFormat detectFormat(Uint8List bytes) =>
      _detectFormat(ByteData.sublistView(bytes));

  static ImageFormat _detectFormat(ByteData data) {
    if (hasPngSignature(data)) return ImageFormat.png;
    if (hasBmpSignature(data)) return ImageFormat.bmp;
    if (hasIcoSignature(data)) return ImageFormat.ico;
    if (hasPsdSignature(data)) return ImageFormat.psd;
    return ImageFormat.unknown;
  }

  /// Reads available metadata, including from partially present headers.
  static ImageInfo probe(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    return switch (_detectFormat(data)) {
      ImageFormat.png => probePng(data),
      ImageFormat.bmp => probeBmp(data),
      ImageFormat.ico => probeIco(data),
      ImageFormat.psd => probePsd(data),
      _ => const ImageInfo(ImageFormat.unknown),
    };
  }
}
