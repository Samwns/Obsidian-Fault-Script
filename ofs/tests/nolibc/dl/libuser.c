/* depende da libbase: JUMP_SLOT/GLOB_DAT para add e base_val */
extern int add(int, int);
extern int base_val;
int twice(int x) { return add(x, x) + base_val; }
int peek(void) { return base_val * 10; }
