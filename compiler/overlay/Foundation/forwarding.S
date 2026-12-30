// Two functions of Apple's runtime that libobjc2 lacks. Libraries that watch methods, such as RxCocoa, are built on them.
// Both look up a method with the registers of the call put aside, and then jump to it as if it had been called.
#if defined(__x86_64__)
.macro keep
  pushq %rbp
  movq %rsp, %rbp
  subq $192, %rsp
  movq %rdi, (%rsp)
  movq %rsi, 8(%rsp)
  movq %rdx, 16(%rsp)
  movq %rcx, 24(%rsp)
  movq %r8, 32(%rsp)
  movq %r9, 40(%rsp)
  movq %rax, 48(%rsp)
  movaps %xmm0, 64(%rsp)
  movaps %xmm1, 80(%rsp)
  movaps %xmm2, 96(%rsp)
  movaps %xmm3, 112(%rsp)
  movaps %xmm4, 128(%rsp)
  movaps %xmm5, 144(%rsp)
  movaps %xmm6, 160(%rsp)
  movaps %xmm7, 176(%rsp)
.endm
.macro go
  movq %rax, %r11
  movq (%rsp), %rdi
  movq 8(%rsp), %rsi
  movq 16(%rsp), %rdx
  movq 24(%rsp), %rcx
  movq 32(%rsp), %r8
  movq 40(%rsp), %r9
  movq 48(%rsp), %rax
  movaps 64(%rsp), %xmm0
  movaps 80(%rsp), %xmm1
  movaps 96(%rsp), %xmm2
  movaps 112(%rsp), %xmm3
  movaps 128(%rsp), %xmm4
  movaps 144(%rsp), %xmm5
  movaps 160(%rsp), %xmm6
  movaps 176(%rsp), %xmm7
  leave
  jmpq *%r11
.endm
// The registers in which the receiver and the selector arrive
.macro forward name, receiver, selector
.globl \name
.type \name, @function
.p2align 4
\name:
  endbr64
  keep
  movq \receiver, %rdi
  movq \selector, %rsi
  movq __objc_msg_forward2@GOTPCREL(%rip), %rax
  callq *(%rax)
  go
.size \name, . - \name
.endm
.macro super name, super, selector, slot
.globl \name
.type \name, @function
.p2align 4
\name:
  endbr64
  keep
  movq \super, %rdi
  movq \selector, %rsi
  movq (%rdi), %r10
  movq %r10, \slot(%rsp)
  callq objc_msg_lookup_super@PLT
  go
.size \name, . - \name
.endm
.text
// Results that don't fit into registers have a place that comes first.
forward _objc_msgForward, %rdi, %rsi
forward _objc_msgForward_stret, %rsi, %rdx
super objc_msgSendSuper, %rdi, %rsi, 0
super objc_msgSendSuper_stret, %rsi, %rdx, 8
#endif
.section .note.GNU-stack, "", @progbits
