/* biblioteca base: funcao, variavel (GLOB_DAT), ponteiro em dados (RELATIVE), construtor (init_array) */
int base_val = 42;
static const char *msg = "ola do libbase";
int *ptr_to_base = &base_val;
int init_flag = 0;
__attribute__((constructor)) static void base_init(void) { init_flag = 7; }
int add(int a, int b) { return a + b; }
const char *get_msg(void) { return msg; }
void *memcpy(void *d, const void *s, unsigned long n);
__attribute__((noinline)) int copia(char *d, const char *s, unsigned long n) { memcpy(d, s, n); return (int)n; }
