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
s8 f8(s8 v) { v.a += 1; v.b *= 2.0f; return v; }
s12 f12(s12 v) { v.a += 1; v.c *= 2.0f; return v; }
s16 f16(s16 v) { v.d *= 2.0; v.l += 1; return v; }
s24 f24(s24 v) { v.a += 1; v.c -= 3; return v; }
s32 f32s(s32 v) { v.x[0] += 1.0; v.x[3] *= -1.0; return v; }
hfa2 fh2(hfa2 v) { v.x += 1.0; v.y *= 4.0; return v; }
hfa4 fh4(hfa4 v) { v.x += 1.0; v.w *= 2.0; return v; }
hfa3f fh3(hfa3f v) { v.x += 1.0f; v.z *= 3.0f; return v; }
s12i f12i(s12i v) { v.b += 7; v.c = -v.a; return v; }
s16 fexh(int64_t a,int64_t b,int64_t c,int64_t d,int64_t e,int64_t f, s16 v) { v.l += a+b+c+d+e+f; return v; }
s16 fexs(double a,double b,double c,double d,double e,double f,double g,double h, s16 v) { v.d += a+h; return v; }
