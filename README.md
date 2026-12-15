# Aspose.Imaging FOSS for Dart

A pure Dart port of the C# ImageProbe for reading image metadata from headers. It supports all 14 upstream formats using only Dart SDK libraries. Byte arrays and streams work on native and web targets. Local file paths are available on platforms with `dart:io`.

## Installation

Use Dart 3.3 or later in the 3.x series. Clone this repository or extract the package archive into a directory next to your application. Add a path dependency in your application's `pubspec.yaml` and run `dart pub get`.

```yaml
dependencies:
  aspose_imaging_foss:
    path: ../Aspose.Imaging-FOSS-for-Dart
```

## Reading metadata

```dart
import 'dart:typed_data';
import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

void inspect(Uint8List bytes) {
  final info = ImageProbe.probe(bytes);
  print([info.format.name, info.width, info.height, info.bitDepth, info.frameCount]);
}
```

Use `ImageProbe.detectFormat(bytes)` for signature detection alone. Unrecognized input returns `ImageFormat.unknown`. A truncated header can still identify the format. Unavailable metadata fields are null. Run `dart run example/example.dart` from the package directory to try a one-pixel PNG.

## Files and streams

```dart
import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';

Future<void> inspectFile(String path) async {
  final info = await ImageProbe.probeFile(path);
  print([info.format.name, info.width, info.height]);
}

Future<ImageInfo> inspectDownload(Stream<List<int>> chunks) =>
    ImageProbe.probeStream(chunks);
```

- `probeFile(path)` runs the file reads and metadata parsing in a background isolate. `probeFileSync(path)` performs the same work on the calling isolate. Both open a regular file at offset zero, seek to the required ranges with a 4 KiB read buffer and close the file on success or failure. File errors propagate to the caller. On the web, both methods report `UnsupportedError`.
- `probeStream(stream)` copies incoming chunks and buffers the entire finite stream for random access. Prefer the file API for large local images.
- `detectFormatStream(stream)` uses up to 132 bytes. It cancels the subscription once the signature buffer is full and discards any remaining bytes in that chunk. For a single-subscription stream, call `probeStream` directly if you also need metadata. Both stream methods propagate read errors.

## Flutter

For an asset declared in your app's `pubspec.yaml`, call `inspectAsset(DefaultAssetBundle.of(context), 'assets/photo.png')`. The byte view respects the asset's offset and length. A `MemoryImage` already supplies the bytes. On mobile and desktop, a `FileImage` can be probed directly by path.

```dart
import 'dart:typed_data';
import 'package:aspose_imaging_foss/aspose_imaging_foss.dart';
import 'package:flutter/painting.dart' show FileImage, MemoryImage;
import 'package:flutter/services.dart' show AssetBundle;

Future<ImageInfo> inspectAsset(AssetBundle bundle, String key) async {
  final data = await bundle.load(key);
  return ImageProbe.probe(Uint8List.sublistView(data));
}

ImageInfo inspectMemoryImage(MemoryImage image) => ImageProbe.probe(image.bytes);

Future<ImageInfo> inspectFileImage(FileImage image) =>
    ImageProbe.probeFile(image.file.path);
```

## Format details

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
| 9 (implemented) | File and stream entry points, asynchronous reads and Flutter integration examples |
| 10 (implemented) | Full differential corpus, browser and VM CI, and release packaging |

## Verification

The quick checks use 1,217 checked-in cases and require only the Dart SDK. CI runs them on Dart 3.3.0 and the stable SDK.

```sh
dart pub get --offline
dart analyze
dart run test/reference_test.dart
dart run test/stream_test.dart
dart run test/file_test.dart
```

The tests check every C# reference case against byte arrays, offset views, fragmented streams and local files. Run the portable checks through the JavaScript backend with Node.js.

```sh
mkdir -p build
dart compile js test/reference_test.dart -o build/reference.js
node build/reference.js
dart compile js test/stream_test.dart -o build/stream.js
node -e "globalThis.self = globalThis; require('./build/stream.js')"
```

### Full comparison with C#

Place a checkout of the [C# reference](https://github.com/aspose-imaging-foss/Aspose.Imaging-FOSS-for-.NET/tree/0f8899ff8372f6fd5b0d374a1c6b532b7c4cf92f) at that revision in the sibling directory `Aspose.Imaging.Foss`. On Linux, install the .NET 10 SDK, a stable Dart SDK, Firefox and Chrome. Set `FIREFOX_BIN` or `CHROME_BIN` to override the default executables `firefox` and `google-chrome-stable`.

```sh
dart pub get --offline
bash tool/verify_full.sh
```

The script regenerates the quick fixtures and compares them byte for byte with the checked-in file. It then generates 28,156 distinct inputs under `build/full/`, including every prefix, single-byte inversions and competing DICOM signatures. The VM checks bytes, offset views, streams and both file APIs. Firefox and Chrome run the byte and stream checks in headless mode with temporary profiles. CI passes the same compiled JavaScript file to desktop Safari on macOS. Packaging requires all three browsers to pass. Each check compares the available format, dimensions, bit depth and frame count with the C# results.

To test just Firefox, prepare the corpus and browser build once, then run the Firefox step. Repeat the first command after changing the library or tests.

```sh
bash tool/verify_full.sh --prepare-only
dart run tool/run_browser.dart firefox
```

To test Safari locally, use a Mac with the Dart and .NET SDKs and the same C# checkout. [Enable Safari WebDriver](https://developer.apple.com/documentation/safari-developer-tools/macos-enabling-webdriver) once with `safaridriver --enable`. Run the following in a logged-in desktop session. The runner opens an automated Safari window and closes the session after the checks.

```sh
dart pub get --offline
bash tool/verify_full.sh --prepare-only
dart run tool/run_browser.dart safari
```

To intentionally refresh the quick fixtures after updating the reference, run:

```sh
dotnet run --project tool/reference -- test/fixtures/reference.dart
```

## Packaging

From a clean checkout on Linux with GNU tar and access to pub.dev, run `bash tool/package.sh`. This validates the package with `dart pub publish --dry-run`, creates `build/aspose_imaging_foss-<version>.tar.gz` and runs the example in a separate application using the extracted archive. The archive includes the library, example, package manifest, README, changelog and license. CI saves the verified archive as a workflow artifact. No publication credentials are needed.

Licensed under the [MIT License](LICENSE).
