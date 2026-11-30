extern "c" fn printf(fmt: [*:0]const u8, ...) c_int;
extern "c" fn malloc(size: usize) ?*anyopaque;
extern "c" fn free(ptr: ?*anyopaque) void;
extern "c" fn memcpy(dst: *anyopaque, src: *const anyopaque, n: usize) ?*anyopaque;

// Copia os dois lados a cada passo, com o tamanho carregado (sem strlen).
const Str = struct { p: [*]u8, n: usize };

fn cat(a: Str, b: []const u8) Str {
    const r: [*]u8 = @ptrCast(malloc(a.n + b.len + 1).?);
    _ = memcpy(r, a.p, a.n);
    _ = memcpy(r + a.n, b.ptr, b.len);
    r[a.n + b.len] = 0;
    free(a.p);
    return .{ .p = r, .n = a.n + b.len };
}

fn empty() Str {
    const p: [*]u8 = @ptrCast(malloc(1).?);
    p[0] = 0;
    return .{ .p = p, .n = 0 };
}

pub fn main() void {
    var chunk = empty();
    var k: usize = 0;
    while (k < 64) : (k += 1) chunk = cat(chunk, "abcdefghijklmnop");
    var s = empty();
    var j: usize = 0;
    while (j < 1024) : (j += 1) s = cat(s, chunk.p[0..chunk.n]);
    const n: usize = s.n;
    var h: i64 = 0;
    var i: usize = 0;
    while (i < n) : (i += 1) {
        h = @rem(h * 31 + @as(i64, s.p[i]), 1000003);
    }
    _ = printf("%ld\n%ld\n", @as(c_long, @intCast(n)), @as(c_long, @intCast(h)));
}
