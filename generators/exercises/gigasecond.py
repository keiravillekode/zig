import re

HEADER = "const DateTime = gigasecond.DateTime;\n"

_FIELDS = ["year", "month", "day", "hour", "minute", "second"]


def _datetime(s):
    """ "2015-01-24" or "2015-01-24T22:00:00" -> a Zig `DateTime` literal."""
    numbers = [int(n) for n in re.findall(r"\d+", s)]
    inner = ", ".join(f".{f} = {n}" for f, n in zip(_FIELDS, numbers))
    return f".{{ {inner} }}"


def gen_case(case):
    comment = ""
    if case.get("comment"):
        comment = f"    // {case['comment']}\n"
    return (
        f"{comment}"
        f"    const moment: DateTime = {_datetime(case['input']['moment'])};\n"
        f"    const expected: DateTime = {_datetime(case['expected'])};\n"
        "    try testing.expectEqual(expected, gigasecond.add(moment));\n"
    )
