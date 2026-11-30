#include <stdio.h>
#include <stdint.h>
typedef struct { int32_t a; float b; } s8;
typedef struct { int32_t a; int32_t b; float c; } s12;
typedef struct { double d; int64_t l; } s16;
typedef struct { int64_t a, b, c; } s24;
typedef struct { double x[4]; } s32;
typedef struct { double x, y; } hfa2;
typedef struct { double x, y, z, w; } hfa4;
typedef struct { float x, y, z; } hfa3f;
typedef struct { int32_t a, b, c; } s12i;
s8 f8(s8 v); s12 f12(s12 v); s16 f16(s16 v); s24 f24(s24 v); s32 f32s(s32 v);
hfa2 fh2(hfa2 v); hfa4 fh4(hfa4 v); hfa3f fh3(hfa3f v); s12i f12i(s12i v);
s16 fexh(int64_t a,int64_t b,int64_t c,int64_t d,int64_t e,int64_t f, s16 v);
s16 fexs(double a,double b,double c,double d,double e,double f,double g,double h, s16 v);
int main(void) {
  s8 a = {5, 1.5f}; s8 ra = f8(a); printf("%d %g\n", ra.a, ra.b);
  s12 b = {5, 6, 1.5f}; s12 rb = f12(b); printf("%d %d %g\n", rb.a, rb.b, rb.c);
  s16 c = {1.5, -9}; s16 rc = f16(c); printf("%g %lld\n", rc.d, (long long)rc.l);
  s24 d = {10, 20, 30}; s24 rd = f24(d); printf("%lld %lld %lld\n", (long long)rd.a, (long long)rd.b, (long long)rd.c);
  s32 e = {{2.5, 0, 0, 4.0}}; s32 re = f32s(e); printf("%g %g\n", re.x[0], re.x[3]);
  hfa2 f = {1.25, 2.5}; hfa2 rf = fh2(f); printf("%g %g\n", rf.x, rf.y);
  hfa4 g = {1, 2, 3, 4.5}; hfa4 rg = fh4(g); printf("%g %g\n", rg.x, rg.w);
  hfa3f h = {1.5f, 2.0f, -1.0f}; hfa3f rh = fh3(h); printf("%g %g\n", rh.x, rh.z);
  s12i k = {4, 5, 6}; s12i rk = f12i(k); printf("%d %d %d\n", rk.a, rk.b, rk.c);
  s16 m = {0.5, 100}; s16 rm = fexh(1,2,3,4,5,6, m); printf("%g %lld\n", rm.d, (long long)rm.l);
  s16 rn = fexs(1,2,3,4,5,6,7,8, m); printf("%g %lld\n", rn.d, (long long)rn.l);
  return 0;
}
