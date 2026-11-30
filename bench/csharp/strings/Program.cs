using System;
static class P {
    static void Main() {
        string chunk = "";
        for (int k = 0; k < 64; k++) chunk += "abcdefghijklmnop";
        string s = "";
        for (int j = 0; j < 1024; j++) s += chunk;
        long n = s.Length, h = 0;
        for (int i = 0; i < s.Length; i++) h = (h * 31 + s[i]) % 1000003;
        Console.WriteLine(n);
        Console.WriteLine(h);
    }
}
