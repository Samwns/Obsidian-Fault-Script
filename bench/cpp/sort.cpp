#include <cstdio>
static long a[100000];
static void qs(long lo, long hi) {
    if (lo >= hi) return;
    long m = (lo + hi) / 2, p = a[m];
    a[m] = a[hi]; a[hi] = p;
    long s = lo;
    for (long i = lo; i < hi; i++)
        if (a[i] < p) { long t = a[i]; a[i] = a[s]; a[s] = t; s++; }
    a[hi] = a[s]; a[s] = p;
    qs(lo, s - 1); qs(s + 1, hi);
}
int main() {
    long n = 100000, x = 12345;
    for (long k = 0; k < n; k++) { x = (x * 1103515245 + 12345) % 2147483648L; a[k] = x; }
    qs(0, n - 1);
    long c = 0;
    for (long i = 0; i < n; i++) c = (c + a[i] % 1000003 * (i + 1)) % 1000000007;
    std::printf("%ld\n%ld\n%ld\n", a[0], a[n - 1], c);
    return 0;
}
