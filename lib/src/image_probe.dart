import 'dart:math' show min;
import 'dart:typed_data';

import 'bmp.dart';
import 'dicom.dart';
import 'djvu.dart';
import 'emf.dart';
import 'file_stub.dart' if (dart.library.io) 'file_io.dart' as io;
import 'gif.dart';
import 'heif.dart';
import 'ico.dart';
import 'image_info.dart';
import 'jpeg.dart';
import 'png.dart';
import 'probe_data.dart';
import 'psd.dart';
import 'tiff.dart';
import 'webp.dart';
import 'wmf.dart';

abstract final class ImageProbe {
  /// Identifies the format from its signature within [bytes].
  static ImageFormat detectFormat(Uint8List bytes) => _detectFormat(
      ByteData.sublistView(bytes, 0, min(bytes.length, signatureBytes)));

  /// Reads at most 132 signature bytes, then cancels the subscription.
  /// The rest of the final chunk is discarded.
  static Future<ImageFormat> detectFormatStream(
      Stream<List<int>> stream) async {
    final header = Uint8List(signatureBytes);
    var used = 0;
    await for (final chunk in stream) {
      final count = min(chunk.length, signatureBytes - used);
      header.setRange(used, used + count, chunk);
      used += count;
      if (used == signatureBytes) break;
    }
    return _detectFormat(ByteData.sublistView(header, 0, used));
  }

  /// Buffers a finite byte stream for random access. Read errors propagate.
  static Future<ImageInfo> probeStream(Stream<List<int>> stream) async {
    final bytes = BytesBuilder();
    await for (final chunk in stream) {
      bytes.add(chunk);
    }
    return probe(bytes.takeBytes());
  }

  /// Probes a local file in a background isolate on dart:io platforms.
  static Future<ImageInfo> probeFile(String path) => io.readFile(path, _probe);

  /// Probes a local file synchronously on dart:io platforms.
  static ImageInfo probeFileSync(String path) => io.readFileSync(path, _probe);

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
  static ImageInfo probe(Uint8List bytes) => _probe(ProbeData.bytes(bytes));

  static ImageInfo _probe(ProbeData data) {
    final header = data.header;
    final format = _detectFormat(header);
    return switch (format) {
      ImageFormat.png => probePng(data),
      ImageFormat.jpeg => probeJpeg(data),
      ImageFormat.gif => probeGif(data),
      ImageFormat.bmp => probeBmp(header),
      ImageFormat.webp => probeWebP(data),
      ImageFormat.ico => probeIco(header),
      ImageFormat.tiff => probeTiff(data),
      ImageFormat.psd => probePsd(header),
      ImageFormat.emf => probeEmf(header),
      ImageFormat.wmf => probeWmf(header),
      ImageFormat.dicom => probeDicom(data),
      ImageFormat.djvu => probeDjVu(data),
      ImageFormat.avif || ImageFormat.heic => probeHeif(data, format),
      ImageFormat.unknown => const ImageInfo(ImageFormat.unknown),
    };
  }
}
