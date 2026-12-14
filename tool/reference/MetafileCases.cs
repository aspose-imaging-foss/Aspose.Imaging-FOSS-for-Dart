using System;
using static Aspose.Imaging.Foss.Tests.SampleImages;

internal static class MetafileCases
{
    public static (string Name, byte[] Data)[] Create()
    {
        var emf = Emf(20, 30);
        return [
            ("emf-single-pixel", EmfWithBounds(5, 5, 5, 5)),
            ("emf-negative-origin", EmfWithBounds(-400, -300, 99, 49)),
            ("emf-empty", EmfWithBounds(0, 0, -1, -1)),
            ("emf-overflow", EmfWithBounds(int.MinValue, 0, int.MaxValue, 9)),
            ("emf-int-limit", EmfWithBounds(int.MinValue, 0, -2, int.MaxValue)),
            ("emf-wrong-type", [2, .. emf[1..]]),
            ("emf-wrong-signature", [.. emf[..40], .. " EMX"u8]),
            ("wmf-swapped", WmfWithBounds(3000, 1500, 0, 0, 1440)),
            ("wmf-negative-origin", WmfWithBounds(-50, -100, 1, 10, 100)),
            ("wmf-small", WmfWithBounds(0, 0, 1, 15, 1440)),
            ("wmf-full-range", WmfWithBounds(short.MinValue, short.MaxValue, short.MaxValue, short.MinValue, 1)),
            ("wmf-zero-units", WmfWithBounds(1, 2, 3, 4, 0)),
            ("wmf-standard-memory", Convert.FromHexString("010009000003000000000000000000000000")),
            ("wmf-standard-disk", Convert.FromHexString("020009000001")),
            ("wmf-invalid-type", Convert.FromHexString("030009000003")),
            ("wmf-invalid-size", Convert.FromHexString("010008000003")),
            ("wmf-invalid-version", Convert.FromHexString("010009000002"))
        ];
    }
}
