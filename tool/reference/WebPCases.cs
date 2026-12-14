using System;
using System.Buffers.Binary;
using System.IO;
using Aspose.Imaging.Foss.Tests;
using static Aspose.Imaging.Foss.Tests.SampleImages;

internal static class WebPCases
{
    public static (string Name, byte[] Data)[] Create()
    {
        var lossy = WebPLossy(320, 240);
        var lossless = WebPLossless(84, 64);
        var extended = WebPExtended(70000, 16777216);
        var animation = File.ReadAllBytes(Path.Combine(AppContext.BaseDirectory, "animation.webp"));
        // The trailing XMP payload also contains the text "ANMF".
        int xmp = animation.AsSpan().IndexOf("XMP "u8);
        int lastFrame = animation.AsSpan(0, xmp).LastIndexOf("ANMF"u8);
        var truncated = animation[..(lastFrame + 12)];
        var anim = Chunk("ANIM", 6);
        var frame = Chunk("ANMF", 24);
        return [
            ("webp-lossy", lossy), ("webp-lossless", lossless), ("webp-extended", extended),
            ("webp-other-riff", [.. lossy[..8], .. "WAVE"u8, .. lossy[12..]]),
            ("webp-other-container", [.. "RIFX"u8, .. lossy[4..]]),
            ("webp-unknown-chunk", [.. lossy[..12], .. "JUNK"u8, .. lossy[16..]]),
            ("webp-scaled", [.. lossy[..26], 0x40, 0xc1, 0xf0, 0x80]),
            ("webp-zero-width", WebPLossy(0, 16383)),
            ("webp-bad-start-code", [.. lossy[..25], 0, .. lossy[26..]]),
            ("webp-bad-lossless-signature", [.. lossless[..20], 0, .. lossless[21..]]),
            ("webp-lossless-high-bits", [.. lossless[..21], 0xff, 0xff, 0xff, 0xff]),
            ("webp-one-pixel", WebPLossless(1, 1)),
            ("webp-animation", animation),
            ("webp-riff-two-frames", WithSize(animation, 4, (uint)(lastFrame - 8))),
            ("webp-truncated", truncated),
            ("webp-truncated-resized", WithSize(truncated, 4, (uint)(truncated.Length - 8))),
            ("webp-no-frames", Animated(anim)),
            ("webp-frame-before-anim", Animated(frame, anim)),
            ("webp-duplicate-anim", Animated(anim, frame, anim)),
            ("webp-bad-anim-size", Animated(Chunk("ANIM", 5), frame)),
            ("webp-short-frame", Animated(anim, frame, Chunk("ANMF", 23))),
            ("webp-odd-padding", Animated(Chunk("XMP ", 3), anim, frame, Chunk("ANMF", 25))),
            ("webp-partial-chunk", Animated(anim, frame, [1, 2, 3])),
            ("webp-huge-chunk", Animated(anim, frame, WithSize(frame, 4, uint.MaxValue))),
            ("webp-short-vp8x", WithSize(Animated(anim, frame), 16, 9)),
            ("webp-odd-vp8x", WithSize(Animated([0, 0], anim, frame), 16, 11)),
            ("webp-huge-vp8x", WithSize(Animated(anim, frame), 16, uint.MaxValue)),
            ("webp-huge-riff", WithSize(Animated(anim, frame), 4, uint.MaxValue))
        ];
    }

    private static byte[] WithSize(byte[] source, int offset, uint size)
    {
        var copy = (byte[])source.Clone();
        BinaryPrimitives.WriteUInt32LittleEndian(copy.AsSpan(offset), size);
        return copy;
    }

    private static byte[] Chunk(string type, int size) =>
        new ByteBuilder().Ascii(type).UInt32LE((uint)size).Zeros(size + (size & 1)).ToArray();

    private static byte[] Animated(params byte[][] chunks)
    {
        var header = WebPExtended(321, 123);
        header[20] = 2;
        var builder = new ByteBuilder().Bytes(header);
        foreach (var chunk in chunks) builder.Bytes(chunk);
        var data = builder.ToArray();
        return WithSize(data, 4, (uint)(data.Length - 8));
    }
}
