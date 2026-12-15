using System;
using System.Collections.Generic;
using Aspose.Imaging.Foss.Tests;
using static Aspose.Imaging.Foss.Tests.SampleImages;

internal static class DicomCases
{
    public static IEnumerable<(string Name, byte[] Data)> Create(bool includePrefixes)
    {
        var header = Dicom();
        var full = DicomWithPixelInfo(513, 1025, 16);
        var implicitVr = DicomWithPixelInfo(514, 1026, 8, ImplicitVrLittleEndian);
        var bigEndian = DicomWithPixelInfo(515, 1027, 12, ExplicitVrBigEndian);
        // Each of the three US elements produced by SampleImages occupies ten bytes.
        var rows = full[^30..^20];
        var columns = full[^20..^10];
        var bits = full[^10..];
        yield return ("dicom-magic-only", header);
        yield return ("dicom-short-magic", header[..^1]);
        yield return ("dicom-wrong-magic", [.. header[..128], .. "DICX"u8]);
        yield return ("dicom-before-djvu", [.. "AT&TFORM"u8, .. full[8..]]);
        yield return ("dicom-after-png", [.. Png(23, 17)[..8], .. full[8..]]);
        yield return ("dicom-implicit", implicitVr);
        yield return ("dicom-big-endian", bigEndian);
        yield return ("dicom-jpeg", DicomWithPixelInfo(300, 400, 8, "1.2.840.10008.1.2.4.50"));
        yield return ("dicom-unknown-syntax", DicomWithPixelInfo(300, 400, 8, "2.25.456"));
        yield return ("dicom-padded-uid", [.. WithUid(ExplicitVrBigEndian + "  \0"), .. bigEndian[^30..]]);
        yield return ("dicom-uid-limit", [.. WithUid(new string('1', 64)), .. rows]);
        yield return ("dicom-uid-too-long", [.. WithUid(new string('1', 65)), .. rows]);
        yield return ("dicom-oversized", DicomWithOversizedTransferSyntaxLength());
        yield return ("dicom-undefined-meta", [.. header, .. Convert.FromHexString("020010004F420000FFFFFFFF"), .. rows]);
        yield return ("dicom-no-meta", [.. header, .. columns, .. bits, .. rows]);
        yield return ("dicom-zero", DicomWithPixelInfo(0, 65535, 0));
        yield return ("dicom-repeated-row", [.. header, .. rows, .. DicomWithPixelInfo(321, 201, 12)[^30..]]);
        yield return ("dicom-stop-after-fields", [.. full, .. DicomWithPixelInfo(1, 2, 3)[^30..]]);
        yield return ("dicom-invalid-row-size", [.. header, .. rows[..6], 0, 0, .. columns, .. bits]);
        yield return ("dicom-pixel-data", [.. header, .. rows, .. Convert.FromHexString("E07F10004F5700000A000000"), .. columns]);
        yield return ("dicom-undefined-sequence", [.. header, .. rows, .. Convert.FromHexString("0800111153510000FFFFFFFF"), .. columns]);
        yield return ("dicom-huge-element", [.. header, .. rows, .. Convert.FromHexString("0800111153510000FEFFFFFF"), .. bits]);
        yield return ("dicom-implicit-undefined", [.. implicitVr[..^20], .. Convert.FromHexString("08001111FFFFFFFF"), .. implicitVr[^20..]]);
        yield return ("dicom-big-endian-long", [.. bigEndian[..^20], .. Convert.FromHexString("0008111153510000000000020000"), .. bigEndian[^20..]]);

        foreach (var vr in new[] { "OB", "OW", "OF", "OD", "OL", "SQ", "UC", "UR", "UT", "UN" })
        {
            var element = new ByteBuilder().UInt16LE(8).UInt16LE(0x1111).Ascii(vr)
                .UInt16LE(0).UInt32LE(10).Bytes(columns).ToArray();
            yield return ($"dicom-skip-{vr}", [.. header, .. rows, .. element, .. bits]);
        }
        if (includePrefixes)
        {
            for (int length = 133; length < full.Length; length++)
                yield return ($"dicom-prefix-{length}", full[..length]);
        }
        else
        {
            // The full generator expands this seed at every byte boundary.
            yield return ("dicom-explicit", full);
        }
    }

    private static byte[] WithUid(string uid) =>
        new ByteBuilder().Bytes(Dicom()).UInt16LE(2).UInt16LE(0x0010)
            .Ascii("UI").UInt16LE(uid.Length).Ascii(uid).ToArray();
}
