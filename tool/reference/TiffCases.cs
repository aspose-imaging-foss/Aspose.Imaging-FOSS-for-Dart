using System;
using System.Buffers.Binary;
using Aspose.Imaging.Foss.Tests;
using static Aspose.Imaging.Foss.Tests.SampleImages;

internal static class TiffCases
{
    public static (string Name, byte[] Data)[] Create()
    {
        // Big-endian LONG width, two inline SHORTs for height and external RGB depths.
        var bigEndian = new ByteBuilder()
            .Ascii("MM").UInt16BE(42).UInt32BE(8)
            .UInt16BE(3)
            .UInt16BE(256).UInt16BE(4).UInt32BE(1).UInt32BE(70001)
            .UInt16BE(257).UInt16BE(3).UInt32BE(2).UInt16BE(513).UInt16BE(123)
            .UInt16BE(258).UInt16BE(3).UInt32BE(3).UInt32BE(50)
            .UInt32BE(56)
            .UInt16BE(12).UInt16BE(10).UInt16BE(8)
            .UInt16BE(0).UInt32BE(0)
            .ToArray();
        var twoPages = TiffWithPages(640, 480, 16, 2);
        var cycle = (byte[])twoPages.Clone();
        BinaryPrimitives.WriteUInt32LittleEndian(cycle.AsSpan(cycle.Length - 4), 8);
        var differentPages = TiffWithPages(80, 60, 8, 2);
        Tiff(320, 200, 16).AsSpan(8).CopyTo(differentPages.AsSpan((int)TiffTrailerOffset(3)));
        return [
            ("tiff-big-endian", bigEndian),
            ("tiff-first-page-metadata", differentPages),
            ("tiff-cycle", cycle),
            ("tiff-self-reference", TiffWithSelfReferencingIfd(300, 150, 8)),
            ("tiff-no-directory", Convert.FromHexString("49492A0000000000")),
            ("tiff-partial-offset", Convert.FromHexString("49492A0001")),
            ("tiff-offset-past-end", Convert.FromHexString("4D4D002AFFFFFFFF")),
            ("tiff-bigtiff-signature", Convert.FromHexString("49492B0008000000")),
            ("tiff-wrong-byte-order", Convert.FromHexString("4D4D2A0000000008")),
            ("tiff-dangling-next", [.. twoPages[..^4], 255, 255, 255, 255]),
            ("tiff-mixed-fields", TiffWithEntries([
                (256, 4, 1, 90000), (257, 3, 2, 0x12345678), (258, 3, 3, TiffTrailerOffset(3))
            ], [8, 0, 10, 0, 12, 0])),
            ("tiff-external-long", TiffWithEntries([
                (256, 4, 2, TiffTrailerOffset(3)), (257, 3, 1, 321), (258, 3, 1, 16)
            ], [0x70, 0x11, 1, 0, 0, 0, 0, 0])),
            ("tiff-zero-and-overflow", TiffWithEntries([
                (256, 4, 1, 0x80000000), (257, 4, 1, 0x7fffffff), (258, 3, 1, 0)
            ])),
            ("tiff-invalid-fields", TiffWithEntries([
                (256, 2, 1, 800), (257, 3, 0, 600), (258, 3, 3, uint.MaxValue)
            ])),
            ("tiff-short-trailer", TiffWithEntries([
                (256, 3, 1, 800), (257, 3, 1, 600), (258, 3, 3, TiffTrailerOffset(3))
            ], [8])),
            ("tiff-large-count", TiffWithEntries([(258, 4, uint.MaxValue, TiffTrailerOffset(1))], [16, 0, 0, 0])),
            ("tiff-repeated-tag", TiffWithEntries([
                (256, 4, 1, 91), (274, 3, 1, 3), (256, 3, 1, 123), (257, 4, 1, 456)
            ]))
        ];
    }
}
