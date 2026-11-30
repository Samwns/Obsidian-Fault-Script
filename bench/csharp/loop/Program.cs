using System;
static class P {
    static void Main() {
        long s = 0;
        for (long i = 0; i < 100000000; i++) s = (s + i * i) % 1000000007;
        Console.WriteLine(s);
    }
}
