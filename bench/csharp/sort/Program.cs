using System;
static class P {
    static long[] a = new long[100000];

    static void Qs(long lo, long hi) {
        if (lo >= hi) return;
        long m = (lo + hi) / 2, p = a[m];
        a[m] = a[hi]; a[hi] = p;
        long s = lo;
        for (long i = lo; i < hi; i++)
            if (a[i] < p) { long t = a[i]; a[i] = a[s]; a[s] = t; s++; }
        a[hi] = a[s]; a[s] = p;
        Qs(lo, s - 1); Qs(s + 1, hi);
    }

    static void Main() {
        long n = 100000, x = 12345;
        for (long k = 0; k < n; k++) { x = (x * 1103515245 + 12345) % 2147483648L; a[k] = x; }
        Qs(0, n - 1);
        long c = 0;
        for (long i = 0; i < n; i++) c = (c + a[i] % 1000003 * (i + 1)) % 1000000007;
        Console.WriteLine(a[0]);
        Console.WriteLine(a[n - 1]);
        Console.WriteLine(c);
    }
}
