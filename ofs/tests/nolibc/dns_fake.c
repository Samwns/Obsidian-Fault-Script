/* Servidor DNS falso (so ferramenta de teste de ofs/tests/nolibc/run.sh): responde A e AAAA em
 * UDP na porta dada, sem sair da maquina. Uso: dns_fake <porta>. Zona fixa:
 *   dns.teste     A 10.1.2.3, AAAA 2001:db8::5
 *   v4only.teste  A 10.9.8.7 (sem AAAA: resposta vazia)
 *   mudo.teste    nao responde (testa timeout e tentativas)
 *   qualquer outro nome: NXDOMAIN
 * Para depois de 600 s (alarm), como rede de seguranca. */
#include <arpa/inet.h>
#include <netinet/in.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/socket.h>
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    alarm(600);
    int port = atoi(argv[1]);
    int fd = socket(AF_INET, SOCK_DGRAM, 0);
    struct sockaddr_in sa;
    memset(&sa, 0, sizeof sa);
    sa.sin_family = AF_INET;
    sa.sin_port = htons((unsigned short)port);
    sa.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(fd, (struct sockaddr *)&sa, sizeof sa) != 0) return 3;
    for (;;) {
        unsigned char q[512], r[1024];
        struct sockaddr_in from;
        socklen_t fl = sizeof from;
        ssize_t n = recvfrom(fd, q, sizeof q, 0, (struct sockaddr *)&from, &fl);
        if (n < 12) continue;
        /* nome da pergunta */
        char name[256];
        int np = 0, pos = 12;
        while (pos < n && q[pos] != 0) {
            int len = q[pos];
            if (np > 0) name[np++] = '.';
            memcpy(name + np, q + pos + 1, len);
            np += len;
            pos += len + 1;
        }
        name[np] = 0;
        pos++; /* terminador */
        int qtype = (q[pos] << 8) | q[pos + 1];
        int qend = pos + 4;
        if (strncasecmp(name, "mudo.teste", 10) == 0 && np == 10) continue;
        /* resposta */
        int known = 0, ans_type = 0, ans_len = 0;
        unsigned char rdata[16];
        if (strcasecmp(name, "dns.teste") == 0) {
            known = 1;
            if (qtype == 1) { ans_type = 1; ans_len = 4; unsigned char a[4] = {10, 1, 2, 3}; memcpy(rdata, a, 4); }
            if (qtype == 28) {
                ans_type = 28; ans_len = 16;
                unsigned char a[16] = {0x20, 0x01, 0x0d, 0xb8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 5};
                memcpy(rdata, a, 16);
            }
        } else if (strcasecmp(name, "v4only.teste") == 0) {
            known = 1;
            if (qtype == 1) { ans_type = 1; ans_len = 4; unsigned char a[4] = {10, 9, 8, 7}; memcpy(rdata, a, 4); }
        }
        int rcode = known ? 0 : 3;
        memset(r, 0, sizeof r);
        r[0] = q[0]; r[1] = q[1];
        r[2] = 0x81; r[3] = 0x80 | rcode;
        r[4] = 0; r[5] = 1;
        r[6] = 0; r[7] = ans_len ? 1 : 0;
        int rp = 12;
        memcpy(r + rp, q + 12, qend - 12);
        rp += qend - 12;
        if (ans_len) {
            r[rp++] = 0xc0; r[rp++] = 0x0c; /* nome: ponteiro para a pergunta */
            r[rp++] = 0; r[rp++] = (unsigned char)ans_type;
            r[rp++] = 0; r[rp++] = 1;
            r[rp++] = 0; r[rp++] = 0; r[rp++] = 0; r[rp++] = 60;
            r[rp++] = 0; r[rp++] = (unsigned char)ans_len;
            memcpy(r + rp, rdata, ans_len);
            rp += ans_len;
        }
        sendto(fd, r, rp, 0, (struct sockaddr *)&from, fl);
    }
    return 0;
}
