import re

from lib import is_error, zstr

HEADER = "const DateTime = swift_scheduling.DateTime;\n"

_FIELDS = ["year", "month", "day", "hour", "minute", "second"]


def _datetime(s):
    """ "2012-02-13T09:00:00" -> a Zig `DateTime` literal."""
    numbers = [int(n) for n in re.findall(r"\d+", s)]
    inner = ", ".join(f".{f} = {n}" for f, n in zip(_FIELDS, numbers))
    return f".{{ {inner} }}"


def gen_case(case):
    comment = ""
    if case.get("comment"):
        comment = f"    // {case['comment']}\n"
    meeting_start = _datetime(case["input"]["meetingStart"])
    call = (
        "swift_scheduling.deliveryDate("
        f"meeting_start, {zstr(case['input']['description'])})"
    )
    expected = case["expected"]
    if is_error(expected):
        return (
            f"{comment}"
            f"    const meeting_start: DateTime = {meeting_start};\n"
            f"    try testing.expectError(error.InvalidDescription, {call});\n"
        )
    return (
        f"{comment}"
        f"    const meeting_start: DateTime = {meeting_start};\n"
        f"    const expected: DateTime = {_datetime(expected)};\n"
        f"    try testing.expectEqual(expected, try {call});\n"
    )
