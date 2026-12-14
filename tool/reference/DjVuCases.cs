using System;
using Aspose.Imaging.Foss.Tests;
using static Aspose.Imaging.Foss.Tests.SampleImages;

internal static class DjVuCases
{
    public static (string Name, byte[] Data)[] Create()
    {
        var directory = Chunk("DIRM", [0x81, 0, 9]);
        var page = Chunk("FORM", DjVu(513, 301)[12..]);
        var info = DjVu(311, 199)[16..];
        return [
            ("djvm", DjVuMultiPage(320, 240, 3)),
            ("djvm-indirect", DjVuMultiPage(110, 120, 3, bundled: false)),
            ("djvm-no-pages", DjVuMultiPage(201, 202, 0)),
            ("djvm-no-directory", Document("DJVM", page)),
            ("djvm-late-directory", Document("DJVM", [.. page, .. directory])),
            ("djvm-missing-first-info", Document("DJVM", [
                .. directory, .. Chunk("FORM", "DJVU"u8.ToArray()), .. page
            ])),
            ("djvm-zero-first-width", Document("DJVM", [
                .. directory, .. Chunk("FORM", DjVu(0, 10)[12..]), .. page
            ])),
            ("djvm-duplicate-directory", Document("DJVM", [
                .. directory, .. page, .. Chunk("DIRM", [1])
            ])),
            ("djvu-unknown-form", Document("DJVI", info)),
            ("djvu-odd-padding", Document("DJVU", [.. Chunk("JUNK", [1, 2, 3]), .. info])),
            ("djvu-short-info", Document("DJVU", [.. Chunk("INFO", [1, 2]), .. info])),
            ("djvu-zero-chunk", Document("DJVU", [.. Chunk("JUNK", []), .. info])),
            ("djvu-huge-chunk", Document("DJVU", [.. "JUNK"u8, 255, 255, 255, 255, .. info])),
            ("djvu-zero-height", DjVu(65535, 0)),
            ("djvu-outside-form", [.. Document("DJVU", []), .. info]),
            ("djvu-bad-magic", [.. "AT&TFRMO"u8, .. DjVu(5, 6)[8..]])
        ];
    }

    private static byte[] Document(string type, byte[] chunks) =>
        new ByteBuilder().Ascii("AT&TFORM").UInt32BE((uint)chunks.Length + 4)
            .Ascii(type).Bytes(chunks).ToArray();

    private static byte[] Chunk(string id, byte[] data) =>
        new ByteBuilder().Ascii(id).UInt32BE((uint)data.Length)
            .Bytes(data).Zeros(data.Length & 1).ToArray();
}
