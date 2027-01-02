pub const DateTime = struct {
    year: i32,
    /// 1 (January) to 12 (December)
    month: u4,
    /// 1 to 31
    day: u5,
    /// 0 to 23
    hour: u5 = 0,
    /// 0 to 59
    minute: u6 = 0,
    /// 0 to 59
    second: u6 = 0,
};

pub const DescriptionError = error{InvalidDescription};

/// Returns the moment by which work that is described by `description`
/// ("NOW", "ASAP", "EOW", "<N>M" or "Q<N>") is due, for a meeting that
/// started at `meeting_start`.
pub fn deliveryDate(meeting_start: DateTime, description: []const u8) DescriptionError!DateTime {
    _ = meeting_start;
    _ = description;
    @compileError("please implement the deliveryDate function");
}
