# Aspose.Imaging FOSS for Dart

A pure Dart port of the C# ImageProbe for reading image metadata from headers. It supports all 14 upstream formats and accepts bytes on native and web targets using only Dart SDK libraries.

## Using the local package

Add a path dependency in your application's `pubspec.yaml` when the two repositories share a parent directory.

```yaml
dependencies:
  aspose_imaging_foss:
    path: ../Aspose.Imaging-FOSS-for-Dart
```

```dart
import 'dart:typed_data';
import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

void inspect(Uint8List bytes) {
  final info = ImageProbe.probe(bytes);
  print([info.format.name, info.width, info.height, info.bitDepth, info.frameCount]);
}
```

Use `ImageProbe.detectFormat(bytes)` for signature detection alone. Unrecognized input returns `ImageFormat.unknown`. A truncated header can still identify the format. Unavailable metadata fields are null.

- PNG reports bit depth per sample. An IDAT chunk indicates a single frame unless an earlier acTL chunk provides the APNG frame count.
- JPEG reports dimensions and sample precision from the first start-of-frame marker before scan data. A height deferred to a later DNL marker is null.
- GIF87a and GIF89a report the logical screen dimensions. Each complete image descriptor counts as a frame, even if the image data is truncated. Frame count is null until the first complete descriptor. Bit depth is null.
- BMP detection checks the DIB header size. OS/2 core headers use unsigned 16-bit dimensions. Top-down bitmaps report a positive height.
- WebP reports dimensions for VP8, VP8L and VP8X. Animated files use the canvas size and the number of frame chunks inside the declared RIFF boundary. An incomplete animation keeps its canvas dimensions and returns a null frame count. Bit depth is null.
- ICO reports the dimensions and bit depth of the first directory entry. A zero dimension represents 256 pixels. The frame count is the number of entries.
- Classic TIFF supports both byte orders. Dimensions and bit depth per sample come from the first image file directory (IFD). The frame count follows the linked directories, stopping at a repeated offset, an unreadable link or 65,536 pages.
- PSD reports the canvas dimensions and bit depth per channel.
- EMF dimensions include both edges of the device-space bounding box.
- WMF reports dimensions at 96 DPI for placeable headers. Dart accepts both the little-endian key used by LibreOffice and the reversed key recognized by the C# reference. Standard WMF headers identify the format only.
- DICOM requires the `DICM` marker at byte offset 128. Width, height and bit depth come from Columns, Rows and Bits Allocated. The probe reads Implicit VR Little Endian and Explicit VR Little or Big Endian. Other transfer syntaxes use Explicit VR Little Endian for metadata. The scan stops at Pixel Data, an undefined length or 100,000 data set elements. Frame count is null.
- DjVu reports page dimensions from the INFO chunk. For complete bundled documents, the count includes embedded pages and excludes thumbnails and shared dictionaries. Indirect and truncated multipage documents return a null page count.
- AVIF and HEIC use the major and compatible brands in the file type box. The probe follows the primary item's property associations to find its dimensions. If the association is unavailable, it uses the image extent with the largest area. Bit depth and frame count are null.

## Porting milestones

| Stage | Deliverable |
| --- | --- |
| 1 (implemented) | Byte-array API, PNG/APNG, C# reference fixtures and portable parity checks |
| 2 (implemented) | BMP, ICO and PSD headers, including legacy BMP size fields |
| 3 (implemented) | JPEG marker traversal and GIF frame counting |
| 4 (implemented) | WebP variants and animation frames |
| 5 (implemented) | TIFF byte orders, dimensions and multipage IFD traversal |
| 6 (implemented) | EMF and WMF bounds and DjVu page metadata |
| 7 (implemented) | DICOM transfer syntaxes and pixel metadata |
| 8 (implemented) | AVIF and HEIC container boxes and primary-image properties |
| 9 | File and stream entry points, asynchronous reads and Flutter integration examples |
| 10 | Full differential corpus, browser and VM CI, and release packaging |

## Verification

```sh
dart pub get --offline
dart analyze
dart run test/reference_test.dart
```

The test checks every C# reference case against both a byte array and a view with a nonzero offset. To run the same checks through the JavaScript backend:

```sh
mkdir -p build
dart compile js test/reference_test.dart -o build/reference.js
node build/reference.js
```

Reference inputs and expected values come from the [C# implementation](https://github.com/aspose-imaging-foss/Aspose.Imaging-FOSS-for-.NET/tree/0f8899ff8372f6fd5b0d374a1c6b532b7c4cf92f). To regenerate them, place a checkout at that revision in the sibling directory `Aspose.Imaging.Foss` and use the .NET 10 SDK:

```sh
dotnet run --project tool/reference -- test/fixtures/reference.dart
```

Licensed under the [MIT License](LICENSE).
