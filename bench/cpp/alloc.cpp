#include <cstdio>
#include <cstdlib>
int main() {
    long s = 0;
    for (long i = 0; i < 1000000; i++) {
        long *a = static_cast<long *>(std::malloc(2 * sizeof(long)));
        *(volatile long *)&a[0] = i;
        *(volatile long *)&a[1] = i + 1;
        s = (s + *(volatile long *)&a[1]) % 1000000007;
        std::free(a);
    }
    std::printf("%ld\n", s);
    return 0;
}
