/* para o teste de DT_RELR: muitos ponteiros em dados (relocacoes RELATIVE empacotadas) */
static int relr_v0, relr_v1, relr_v2, relr_v3, relr_v4, relr_v5, relr_v6, relr_v7;
static int relr_v8, relr_v9, relr_v10, relr_v11, relr_v12, relr_v13, relr_v14, relr_v15;
__attribute__((used)) static int *relr_tab[48] = {
    &relr_v0, &relr_v1, &relr_v2, &relr_v3, &relr_v4, &relr_v5, &relr_v6, &relr_v7,
    &relr_v8, &relr_v9, &relr_v10, &relr_v11, &relr_v12, &relr_v13, &relr_v14, &relr_v15,
    &relr_v0, &relr_v1, &relr_v2, &relr_v3, &relr_v4, &relr_v5, &relr_v6, &relr_v7,
    &relr_v8, &relr_v9, &relr_v10, &relr_v11, &relr_v12, &relr_v13, &relr_v14, &relr_v15,
    &relr_v0, &relr_v1, &relr_v2, &relr_v3, &relr_v4, &relr_v5, &relr_v6, &relr_v7,
    &relr_v8, &relr_v9, &relr_v10, &relr_v11, &relr_v12, &relr_v13, &relr_v14, &relr_v15
};
__attribute__((used)) int relr_check(void) { int ok = 1; for (int i = 0; i < 48; i++) { if (relr_tab[i] == 0) ok = 0; } return ok ? 7 : 0; }
