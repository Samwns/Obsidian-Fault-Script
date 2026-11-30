extern "c" fn printf(fmt: [*:0]const u8, ...) c_int;
extern "c" fn malloc(size: usize) ?*anyopaque;
extern "c" fn free(ptr: ?*anyopaque) void;

pub fn main() void {
    var s: i64 = 0;
    var i: i64 = 0;
    while (i < 1000000) : (i += 1) {
        const p: [*]i64 = @ptrCast(@alignCast(malloc(2 * @sizeOf(i64)).?));
        const v: [*]volatile i64 = @volatileCast(p);
        v[0] = i;
        v[1] = i + 1;
        s = @rem(s + v[1], 1000000007);
        free(@ptrCast(p));
    }
    _ = printf("%ld\n", @as(c_long, @intCast(s)));
}
