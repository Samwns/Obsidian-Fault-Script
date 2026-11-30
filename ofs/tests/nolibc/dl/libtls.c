__thread int tls_x = 5;
int get_tls(void) { return tls_x; }
