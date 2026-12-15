using System;
using System.Collections.Generic;
using System.IO;
using Aspose.Imaging.Foss;
using static Aspose.Imaging.Foss.Tests.SampleImages;

if (args is not ([_] or [_, "--full"]))
    throw new ArgumentException("Supply the output Dart fixture path followed by optional --full.");
bool full = args.Length == 2;
var png = Png(123, 45);
byte[] WithChunk(string hex) => [.. png[..33], .. Convert.FromHexString(hex), .. png[33..]];
var jpeg = Jpeg(513, 257, 12);
byte[] BeforeFrame(string hex) => [.. jpeg[..2], .. Convert.FromHexString(hex), .. jpeg[2..]];
var gif = GifWithFrames(82, 62, 3);
// Marker-like bytes inside palettes, extensions and image data must be skipped.
byte[] gifWithTables = [
    .. gif[..10], 0x80, 0, 0, // Logical screen with a two-color global table.
    0x3b, 0x21, 0x2c, 0, 0, 0,
    0x21, 0xfe, 2, 0x3b, 0x2c, 1, 0x21, 0, // Two comment sub-blocks.
    .. gif[13..22], 0x81, // First descriptor with a four-color local table.
    0x2c, 0x3b, 0x21, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    2, 1, 0x3b, 2, 0x2c, 0x21, 0, // LZW code size and two data sub-blocks.
    .. gif[27..]
];
var cases = new List<(string Name, byte[] Data)> {
    ("empty", []), ("unrecognized", [1, 2, 3, 4]),
    ("png", png), ("png-overflow-width", Png(-1, 45)), ("png-zero-fields", Png(0, 0, 0)),
    ("png-wrong-chunk-type", [.. png[..12], 0, .. png[13..]]),
    ("png-wrong-ihdr-length", [.. png[..11], 12, .. png[12..]]),
    ("png-ancillary", WithChunk("00000001744558740000000000")),
    ("png-iend-before-idat", WithChunk("0000000049454E4400000000")),
    ("png-oversized-chunk", WithChunk("FFFFFFFF74455874")),
    ("apng", File.ReadAllBytes(Path.Combine(AppContext.BaseDirectory, "animation.png"))),
    ("apng-wrong-length", WithChunk("000000046163544C0000000300000000")),
    ("apng-frame-overflow", WithChunk("000000086163544C800000000000000000000000")),
    ("apng-incomplete", [.. png[..33], .. Convert.FromHexString("000000086163544C00000002")]),
    ("bmp", Bmp(83, -63)), ("bmp-core", BmpCore(65535, 32768, 8)),
    ("bmp-core-zero", BmpCore(0, 0, 0)), ("bmp-zero-depth", Bmp(321, 75, 0)),
    ("bmp-min-height", Bmp(123, int.MinValue)), ("bmp-negative-width", Bmp(-1, 456)),
    ("bmp-text", "BM is also a text prefix"u8.ToArray()),
    ("ico", Ico(32, 32)), ("ico-no-images", Ico(24, 24, imageCount: 0)),
    ("ico-wide", Ico(0, 48, 32, 3)), ("ico-tall", Ico(64, 0, 0, 513)),
    ("ico-max", Ico(0, 0, 32, 65535)), ("ico-cursor", [0, 0, 2, 0, 1, 0]),
    ("psd", Psd(86, 66)), ("psd-zero", Psd(0, 0, 0)),
    ("psd-large", Psd(int.MaxValue, 65537, 16)), ("psd-overflow", Psd(-1, int.MinValue, 32)),
    ("psd-wrong-signature", [.. "8BPT"u8, .. Psd(12, 13)[4..]]),
    ("jpeg", Jpeg(81, 61)), ("jpeg-dnl", Jpeg(65535, 0, 12)),
    ("jpeg-zero-fields", Jpeg(0, 16, 0)), ("jpeg-missing-length", JpegEndingAfterMarker()),
    ("jpeg-zero-length", JpegWithZeroSegmentLength()), ("jpeg-length-one", BeforeFrame("FFE00001")),
    ("jpeg-empty-segment", BeforeFrame("FFFE0002")), ("jpeg-overrun", BeforeFrame("FFE1FFFF")),
    ("jpeg-app", BeforeFrame("FFE10009FFC00007080102")),
    ("jpeg-fill-and-restart", BeforeFrame("FFFFFF01FFD0FFD7FFD8FFD91234FF")),
    ("jpeg-start-of-scan", BeforeFrame("FFDA0002")),
    ("jpeg-short-sof-length", [.. jpeg[..5], 2, .. jpeg[6..]]),
    ("gif", gif), ("gif87a", [.. "GIF87a"u8, .. Gif(513, 257)[6..]]),
    ("gif-invalid-version", [.. "GIF88a"u8, .. gif[6..]]),
    ("gif-zero-dimensions", Gif(0, 0)), ("gif-tables", gifWithTables),
    ("gif-trailer", [.. gif[..27], 0x3b, .. gif[27..]]),
    ("gif-unexpected-block", [.. gif[..27], 0x42, .. gif[27..]]),
    ("gif-truncated-extension", [.. gif[..27], 0x21, 0xfe, 255, .. gif[27..]]),
    ("gif-truncated-global-table", [.. gif[..10], 0x87, .. gif[11..]]),
    ("gif-truncated-local-table", [.. gif[..22], 0x87, .. gif[23..]]),
    ("tiff", TiffWithPages(85, 65, 8, 2)),
    ("emf", Emf(87, 67)), ("wmf", Wmf(88, 68)),
    ("dicom", DicomWithPixelInfo(89, 69, 16)), ("djvu", DjVu(90, 70)),
    ("avif", Avif(91, 71)), ("heic", Heic(92, 72))
};
for (byte marker = 0xc0; marker <= 0xcf; marker++)
{
    // C4, C8 and CC carry other data. Only the second marker supplies their dimensions.
    cases.Add(($"jpeg-marker-{marker:x2}", [0xff, 0xd8, 0xff, marker, .. jpeg[4..], .. Jpeg(32, 16)[2..]]));
}
foreach (uint size in new uint[] { 11, 13, 15, 16, 17, 40, 52, 56, 63, 64, 65, 107, 108, 109, 123, 124, 125, uint.MaxValue })
{
    var bmp = Bmp(320, 240, 32);
    System.Buffers.Binary.BinaryPrimitives.WriteUInt32LittleEndian(bmp.AsSpan(14), size);
    cases.Add(($"bmp-dib-{size}", bmp));
}
cases.AddRange(WebPCases.Create());
cases.AddRange(TiffCases.Create());
cases.AddRange(MetafileCases.Create());
cases.AddRange(DicomCases.Create(includePrefixes: !full));
cases.AddRange(DjVuCases.Create());
cases.AddRange(HeifCases.Create());
if (full)
{
    cases = FullCorpus(cases);
}
else
{
    foreach (var (name, data) in cases.ToArray())
    {
        if (name is not ("png" or "bmp" or "bmp-core" or "ico" or "psd" or "jpeg" or "gif"
            or "webp-lossy" or "webp-lossless" or "webp-extended" or "tiff" or "tiff-big-endian"
            or "emf" or "wmf" or "djvu" or "djvm" or "avif" or "heic-primary")) continue;
        for (int n = 1; n < data.Length; n++) cases.Add(($"{name}-prefix-{n}", data[..n]));
    }
}

using var writer = new StreamWriter(args[0]) { NewLine = "\n" };
writer.WriteLine("// Generated by tool/reference from the C# ImageProbe.\n// dart format off");
writer.WriteLine("const referenceCases = <(String, String, String, String, int?, int?, int?, int?)>[");
foreach (var (name, data) in cases)
{
    string Format(ImageFormat f) => f.ToString().ToLowerInvariant();
    string Value(int? value) => value?.ToString(System.Globalization.CultureInfo.InvariantCulture) ?? "null";
    var info = ImageProbe.Probe(data);
    writer.WriteLine($"  ('{name}', '{Convert.ToBase64String(data)}', '{Format(ImageProbe.DetectFormat(data))}', " +
        $"'{Format(info.Format)}', {Value(info.Width)}, {Value(info.Height)}, {Value(info.BitDepth)}, {Value(info.FrameCount)}),");
}
writer.WriteLine("];");

static List<(string Name, byte[] Data)> FullCorpus(List<(string Name, byte[] Data)> seeds)
{
    var result = new List<(string, byte[])>();
    var seen = new HashSet<string>(StringComparer.Ordinal);
    void Add(string name, byte[] data)
    {
        if (seen.Add(Convert.ToBase64String(data))) result.Add((name, data));
    }

    // Prefer the original fixture name when multiple inputs produce the same bytes.
    foreach (var (name, data) in seeds) Add(name, data);
    foreach (var (name, data) in seeds)
    {
        for (int i = 0; i < data.Length; i++)
        {
            Add($"{name}-prefix-{i}", data[..i]);
            var changed = (byte[])data.Clone();
            changed[i] ^= 0xff;
            Add($"{name}-invert-{i}", changed);
        }

        // Check detection priority when a second signature appears at offset 128.
        var overlap = new byte[132];
        Array.Copy(data, overlap, Math.Min(128, data.Length));
        "DICM"u8.CopyTo(overlap.AsSpan(128));
        Add($"{name}-with-dicom", overlap);
    }
    return result;
}
