extern "c" fn printf(fmt: [*:0]const u8, ...) c_int;

pub fn main() void {
    var s: i64 = 0;
    var i: i64 = 0;
    while (i < 100000000) : (i += 1) {
        s = @rem(s + i * i, 1000000007);
    }
    _ = printf("%ld\n", @as(c_long, @intCast(s)));
}
