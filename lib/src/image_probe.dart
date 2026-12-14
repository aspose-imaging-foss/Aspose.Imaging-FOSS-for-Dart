import 'dart:typed_data';

import 'image_info.dart';
import 'png.dart';

abstract final class ImageProbe {
  /// Identifies the format from its signature within [bytes].
  static ImageFormat detectFormat(Uint8List bytes) =>
      hasPngSignature(bytes) ? ImageFormat.png : ImageFormat.unknown;

  /// Reads available metadata, including from partially present headers.
  static ImageInfo probe(Uint8List bytes) => switch (detectFormat(bytes)) {
        ImageFormat.png => probePng(ByteData.sublistView(bytes)),
        _ => const ImageInfo(ImageFormat.unknown),
      };
}
