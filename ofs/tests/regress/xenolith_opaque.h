/* cabecalho de teste do xenolith: um ponteiro para typedef opaco (FILE_OPACO, sem
   definicao, como FILE) nao pode fazer o mapeador pular a funcao: vira *stone */
typedef struct _opaco_sem_corpo FILE_OPACO;
int fclose(FILE_OPACO *f);
