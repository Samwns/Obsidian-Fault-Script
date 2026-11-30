# Stubs de syscall BSD do macOS x86-64 (como a libsystem_kernel): mov eax, 0x2000000+N ; syscall.
# Numeros BSD conhecidos: exit 1, read 3, write 4, open 5, close 6, getpid 20.
	.text
	.globl _exit
_exit:
	movl $0x2000001, %eax
	syscall
	ret
	.globl _read
_read:
	movl $0x2000003, %eax
	syscall
	ret
	.globl _write
_write:
	movl $0x2000004, %eax
	syscall
	ret
	.globl _open
_open:
	movl $0x2000005, %eax
	syscall
	ret
	.globl _close
_close:
	movl $0x2000006, %eax
	syscall
	ret
	.globl _getpid
_getpid:
	movl $0x2000014, %eax
	syscall
	ret
