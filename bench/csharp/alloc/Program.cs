using System;
static class P {
    // sink força a alocação no heap (evita que o compilador elida o array)
    static long[] sink;

    static void Main() {
        long s = 0;
        for (long i = 0; i < 1000000; i++) {
            long[] a = new long[2];
            sink = a;
            a[0] = i; a[1] = i + 1;
            s = (s + a[1]) % 1000000007;
        }
        Console.WriteLine(s);
    }
}
