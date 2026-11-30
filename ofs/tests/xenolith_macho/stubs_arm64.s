// Stubs de syscall BSD do macOS arm64 (como a libsystem_kernel): mov x16, #N ; svc #0x80.
// Numeros BSD conhecidos: exit 1, read 3, write 4, open 5, close 6, getpid 20.
	.text
	.globl _exit
	.p2align 2
_exit:
	mov x16, #1
	svc #0x80
	ret
	.globl _read
	.p2align 2
_read:
	mov x16, #3
	svc #0x80
	ret
	.globl _write
	.p2align 2
_write:
	mov x16, #4
	svc #0x80
	ret
	.globl _open
	.p2align 2
_open:
	mov x16, #5
	svc #0x80
	ret
	.globl _close
	.p2align 2
_close:
	mov x16, #6
	svc #0x80
	ret
	.globl _getpid
	.p2align 2
_getpid:
	mov x16, #20
	svc #0x80
	ret
