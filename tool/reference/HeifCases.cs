using System;
using System.Buffers.Binary;
using System.Collections.Generic;
using static Aspose.Imaging.Foss.Tests.SampleImages;

internal static class HeifCases
{
    public static IEnumerable<(string Name, byte[] Data)> Create()
    {
        (uint, uint)[] sizes = [(4000, 3000), (1920, 1080)];
        foreach (var brand in new[] { "heic", "heix", "hevc", "hevx", "heim", "heis", "hevm", "hevs" })
            yield return ($"heic-major-{brand}", Heif(brand, ["avif"], [(80, 64)]));

        yield return ("avif-sequence", Heif("avis", ["heic"], [(50, 40)]));
        yield return ("avif-compatible", Heif("mif1", ["mif1", "avif", "miaf"], [(64, 32)]));
        yield return ("avif-compatible-avis", Heif("mif2", ["avis"], [(41, 31)]));
        yield return ("avif-compatible-other", Heif("isom", ["avif"], sizes));
        yield return ("heic-generic", Heif("mif1", ["heic"], sizes));
        yield return ("heic-generic-sequence", Heif("mif2", [], sizes));
        yield return ("heif-unrelated", Heif("isom", ["heic"], sizes));
        yield return ("heic-brand-outside-ftyp", [.. Heic(10, 20)[..8], .. "mif1"u8, 0, 0, 0, 0, .. "avif"u8]);
        var brands = new string[30];
        Array.Fill(brands, "miaf");
        brands[29] = "avif";
        yield return ("heic-brand-past-signature", Heif("mif1", brands, sizes));
        brands[28] = "avif";
        yield return ("avif-brand-at-signature-end", Heif("mif1", brands, sizes));

        byte[] Primary(int pitm, int ipma, bool wide) => Heif("heic", [], sizes, 7,
            [(5, [2]), (7, [1, 3])], pitm, ipma, wide);
        var primary = Primary(0, 0, false);
        yield return ("heic-primary", primary);
        yield return ("heic-primary-wide-indices", Primary(0, 0, true));
        yield return ("heic-primary-wide-pitm", Primary(1, 0, false));
        yield return ("heic-primary-wide-ipma", Primary(0, 1, false));
        yield return ("avif-primary-large-id", Heif("avif", [], sizes, 0x10001,
            [(1, [2]), (0x10001, [0, 1, 3])], 1, 1, true));
        yield return ("heic-grid", Heif("heic", ["mif1"], [(512, 512), (4032, 3024)], 1,
            [(1, [3]), (2, [1, 2]), (3, [1, 2])]));
        yield return ("avif-missing-item", Heif("avif", [], sizes, 7, [(4, [3])]));
        yield return ("heic-invalid-index", Heif("heic", [], sizes, 7, [(7, [0, 1, 4])]));
        yield return ("heic-first-associated", Heif("heic", [], sizes, 7, [(7, [3, 2])]));
        yield return ("avif-no-sizes", Heif("avif", [], []));
        yield return ("heic-largest", Heif("heic", [], [(512, 512), (4032, 3024), (320, 240)]));
        yield return ("heic-area-tie", Heif("heic", [], [(10, 20), (20, 10)]));
        yield return ("avif-area-difference-one", Heif("avif", [],
            [(2000000000, 2000000000), (1999999999, 2000000001)]));
        yield return ("heic-unsigned-area", Heif("heic", [], [(uint.MaxValue, uint.MaxValue), (2, 3)]));
        yield return ("avif-overflow", Avif(int.MinValue, 17));
        yield return ("heic-zero-height", Heic(17, 0));

        var avif = Avif(321, 123);
        yield return ("avif-meta-to-end", WithSize(avif, 16, 0));
        yield return ("avif-invalid-meta-size", WithSize(avif, 16, 7));
        yield return ("avif-oversized-ispe", WithSize(avif, 44, uint.MaxValue));
        yield return ("avif-ispe-past-parent", WithSize(avif, 36, 27));
        yield return ("avif-extended", ExtendedMeta(avif, 56));
        yield return ("avif-invalid-extended", ExtendedMeta(avif, 15));
        yield return ("avif-extended-overflow", ExtendedMeta(avif, ulong.MaxValue));
        yield return ("avif-truncated-extended", ExtendedMeta(avif, 56)[..31]);
    }

    private static byte[] WithSize(byte[] source, int offset, uint size)
    {
        var data = (byte[])source.Clone();
        BinaryPrimitives.WriteUInt32BigEndian(data.AsSpan(offset), size);
        return data;
    }

    private static byte[] ExtendedMeta(byte[] source, ulong size)
    {
        byte[] data = [.. source[..16], 0, 0, 0, 1, .. "meta"u8, .. new byte[8], .. source[24..]];
        BinaryPrimitives.WriteUInt64BigEndian(data.AsSpan(24), size);
        return data;
    }
}
