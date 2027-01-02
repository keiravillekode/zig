from lib import zint, zfloat

# `expectRational` compares the two fields directly, so a result that has not been reduced to
# lowest terms (or that carries its sign on the denominator) is reported as a mismatch.
HEADER = """const Rational = rational_numbers.Rational;

const tolerance = 1e-12;

fn expectRational(comptime T: type, numer: T, denom: T, actual: Rational(T)) !void {
    try testing.expectEqual(numer, actual.numer);
    try testing.expectEqual(denom, actual.denom);
}
"""

def _pair(r):
    # Supplements may give integers beyond 2^53 as strings, so that they survive JSON tools
    # that read numbers as doubles.
    return f"{zint(int(r[0]))}, {zint(int(r[1]))}"


def gen_case(case):
    prop = case["property"]
    inp = case["input"]
    e = case["expected"]
    # Canonical cases use `i32`; supplements may name another integer type.
    ty = inp.get("type", "i32")

    out = ""
    if case.get("comment"):
        out += f"    // {case['comment']}\n"
    out += f"    const R = Rational({ty});\n"

    if prop == "expreal":
        return out + (
            f"    const r = R.init({_pair(inp['r'])});\n"
            f"    try testing.expectApproxEqAbs({zfloat(e)}, r.expReal({zfloat(inp['x'])}), tolerance);\n"
        )

    if prop == "reduce":
        return out + (
            f"    const r = R.init({_pair(inp['r'])});\n"
            f"    try expectRational({ty}, {_pair(e)}, r);\n"
        )

    if prop == "abs":
        return out + (
            f"    const r = R.init({_pair(inp['r'])});\n"
            f"    try expectRational({ty}, {_pair(e)}, r.abs());\n"
        )

    if prop == "exprational":
        return out + (
            f"    const r = R.init({_pair(inp['r'])});\n"
            f"    try expectRational({ty}, {_pair(e)}, r.expRational({inp['n']}));\n"
        )

    # Binary operations: add, sub, mul, div.
    return out + (
        f"    const r1 = R.init({_pair(inp['r1'])});\n"
        f"    const r2 = R.init({_pair(inp['r2'])});\n"
        f"    try expectRational({ty}, {_pair(e)}, r1.{prop}(r2));\n"
    )
