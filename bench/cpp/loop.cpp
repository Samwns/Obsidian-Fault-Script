#include <cstdio>
int main() {
    long s = 0;
    for (long i = 0; i < 100000000; i++) s = (s + i * i) % 1000000007;
    std::printf("%ld\n", s);
    return 0;
}
