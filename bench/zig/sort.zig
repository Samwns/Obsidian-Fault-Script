extern "c" fn printf(fmt: [*:0]const u8, ...) c_int;

var a: [100000]i64 = undefined;

fn qs(lo: i64, hi: i64) void {
    if (lo >= hi) return;
    const m = @divTrunc(lo + hi, 2);
    const p = a[@intCast(m)];
    a[@intCast(m)] = a[@intCast(hi)];
    a[@intCast(hi)] = p;
    var s = lo;
    var i = lo;
    while (i < hi) : (i += 1) {
        if (a[@intCast(i)] < p) {
            const t = a[@intCast(i)];
            a[@intCast(i)] = a[@intCast(s)];
            a[@intCast(s)] = t;
            s += 1;
        }
    }
    a[@intCast(hi)] = a[@intCast(s)];
    a[@intCast(s)] = p;
    qs(lo, s - 1);
    qs(s + 1, hi);
}

pub fn main() void {
    const n: i64 = 100000;
    var x: i64 = 12345;
    var k: i64 = 0;
    while (k < n) : (k += 1) {
        x = @rem(x * 1103515245 + 12345, 2147483648);
        a[@intCast(k)] = x;
    }
    qs(0, n - 1);
    var c: i64 = 0;
    var i: i64 = 0;
    while (i < n) : (i += 1) {
        c = @rem(c + @rem(a[@intCast(i)], 1000003) * (i + 1), 1000000007);
    }
    _ = printf("%ld\n%ld\n%ld\n", @as(c_long, @intCast(a[0])), @as(c_long, @intCast(a[@intCast(n - 1)])), @as(c_long, @intCast(c)));
}
