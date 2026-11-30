/* Referencia da glibc para o teste de tempo sem libc (so ferramenta de teste, run.sh):
 *   tz_ref gen <n> <semente>  imprime instantes (segundos desde 1970), uma linha cada
 *   tz_ref                    le instantes da entrada e imprime localtime_r, gmtime_r, mktime,
 *                             timegm e strftime (formatos de tz_diff.ofs) no mesmo formato de tz_diff.ofs
 * O fuso vem da variavel TZ do ambiente, como no programa sem libc. */
#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static const char *FMT =
    "%a|%A|%b|%B|%c|%C|%d|%D|%e|%F|%g|%G|%H|%I|%j|%k|%l|%m|%M|%p|%P|%r|%R|%s|%S|%T|%u|%U|%V|%w|%W|%x|%X|%y|%Y|%z|%Z|%%|%n|%t|%h|%-d|%_m|%-H|%0e|%-I|%_H|%-j";

static void mostra(const char *rot, struct tm *tm) {
    printf("%s %d %d %d %d %d %d %d %d %d %ld %s\n", rot, tm->tm_sec, tm->tm_min, tm->tm_hour,
           tm->tm_mday, tm->tm_mon, tm->tm_year, tm->tm_wday, tm->tm_yday, tm->tm_isdst,
           (long)tm->tm_gmtoff, tm->tm_zone ? tm->tm_zone : "(null)");
}

int main(int argc, char **argv) {
    if (argc > 1 && strcmp(argv[1], "gen") == 0) {
        long n = argc > 2 ? atol(argv[2]) : 1000;
        srand(argc > 3 ? (unsigned)atoi(argv[3]) : 7u);
        /* instantes fixos: epoca, bordas de 32 bits, 2026 (DST de NY/Londres/Sydney) */
        long long fixos[] = {0, -1, 1, 86399, 951782400LL, 1000000000LL, 1700000000LL,
                             2147483647LL, -2147483648LL, 4102444800LL, 1783000000LL, 1793000000LL,
                             1772600000LL, 1795000000LL, -2208988800LL, 253402300799LL};
        for (size_t i = 0; i < sizeof fixos / sizeof fixos[0]; i++) printf("%lld\n", fixos[i]);
        for (long i = 0; i < n; i++) {
            long long v = ((long long)rand() << 31) ^ rand();
            v = v % (60LL * 365 * 86400);          /* ~1970-2030 */
            if (i % 5 == 0) v = (long long)(rand() % 4000) * 86400LL * 7 + 1700000000LL; /* 2024-2030 */
            if (i % 11 == 0) v = -(long long)(rand() % 2000000000); /* antes de 1970 */
            printf("%lld\n", v);
        }
        return 0;
    }
    char line[128];
    while (fgets(line, sizeof line, stdin)) {
        long long t = strtoll(line, NULL, 10);
        time_t tt = (time_t)t;
        struct tm l, g, c;
        localtime_r(&tt, &l);
        mostra("L", &l);
        gmtime_r(&tt, &g);
        mostra("G", &g);
        c = l;
        printf("M %lld\n", (long long)mktime(&c));
        c = g;
        printf("U %lld\n", (long long)timegm(&c));
        char buf[512];
        size_t n = strftime(buf, sizeof buf, FMT, &l);
        buf[n] = 0;
        printf("F %s\n", buf);
    }
    return 0;
}
