/// Matches the positive, signed 32-bit metadata fields of the C# API.
int? positiveInt32(int value) =>
    value > 0 && value <= 0x7fffffff ? value : null;
