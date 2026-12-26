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

/// Returns the moment that is one gigasecond after `moment`.
pub fn add(moment: DateTime) DateTime {
    _ = moment;
    @compileError("please implement the add function");
}
