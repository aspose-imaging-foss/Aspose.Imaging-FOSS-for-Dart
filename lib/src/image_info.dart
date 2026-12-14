/// Formats in the C# reference API. See the README for porting progress.
enum ImageFormat {
  unknown,
  png,
  jpeg,
  gif,
  bmp,
  webp,
  ico,
  tiff,
  psd,
  emf,
  wmf,
  dicom,
  djvu,
  avif,
  heic,
}

/// Metadata available from an image header. Missing values are null.
final class ImageInfo {
  const ImageInfo(this.format,
      {this.width, this.height, this.bitDepth, this.frameCount});

  final ImageFormat format;
  final int? width;
  final int? height;
  final int? bitDepth;
  final int? frameCount;
}
