import 'dart:typed_data';

import 'bmp.dart';
import 'dicom.dart';
import 'djvu.dart';
import 'emf.dart';
import 'gif.dart';
import 'heif.dart';
import 'ico.dart';
import 'image_info.dart';
import 'jpeg.dart';
import 'png.dart';
import 'psd.dart';
import 'tiff.dart';
import 'webp.dart';
import 'wmf.dart';

abstract final class ImageProbe {
  /// Identifies the format from its signature within [bytes].
  static ImageFormat detectFormat(Uint8List bytes) =>
      _detectFormat(ByteData.sublistView(bytes));

  static ImageFormat _detectFormat(ByteData data) {
    if (hasPngSignature(data)) return ImageFormat.png;
    if (hasJpegSignature(data)) return ImageFormat.jpeg;
    if (hasGifSignature(data)) return ImageFormat.gif;
    if (hasBmpSignature(data)) return ImageFormat.bmp;
    if (hasWebPSignature(data)) return ImageFormat.webp;
    if (hasIcoSignature(data)) return ImageFormat.ico;
    if (hasTiffSignature(data)) return ImageFormat.tiff;
    if (hasPsdSignature(data)) return ImageFormat.psd;
    if (hasEmfSignature(data)) return ImageFormat.emf;
    if (hasWmfSignature(data)) return ImageFormat.wmf;
    if (hasDicomSignature(data)) return ImageFormat.dicom;
    if (hasDjVuSignature(data)) return ImageFormat.djvu;
    return detectHeif(data);
  }

  /// Reads available metadata, including from partially present headers.
  static ImageInfo probe(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final format = _detectFormat(data);
    return switch (format) {
      ImageFormat.png => probePng(data),
      ImageFormat.jpeg => probeJpeg(data),
      ImageFormat.gif => probeGif(data),
      ImageFormat.bmp => probeBmp(data),
      ImageFormat.webp => probeWebP(data),
      ImageFormat.ico => probeIco(data),
      ImageFormat.tiff => probeTiff(data),
      ImageFormat.psd => probePsd(data),
      ImageFormat.emf => probeEmf(data),
      ImageFormat.wmf => probeWmf(data),
      ImageFormat.dicom => probeDicom(data),
      ImageFormat.djvu => probeDjVu(data),
      ImageFormat.avif || ImageFormat.heic => probeHeif(data, format),
      ImageFormat.unknown => const ImageInfo(ImageFormat.unknown),
    };
  }
}
