.eqv M_VAL    2
.eqv OP_FUNCT 0x26

.data
vars:   .word 12, 25, 3, 98, 0, 0, 0, 0
code:   .space 512
nl:     .asciiz "\n"

.text
.globl main

main:
    la      $s0, code
    li      $s1, 0

    li      $a0, 0
    jal     gen_var
    li      $a0, 1
    jal     gen_var
    li      $a0, 3
    jal     gen_const
    li      $a0, '-'
    jal     gen_op
    li      $a0, '+'
    jal     gen_op
    li      $a0, 4
    jal     gen_end

    la      $t0, code
p_loop:
    beq     $t0, $s0, p_done
    lw      $a0, 0($t0)
    li      $v0, 34
    syscall
    la      $a0, nl
    li      $v0, 4
    syscall
    addi    $t0, $t0, 4
    j       p_loop

p_done:
    la      $a0, vars
    la      $t9, code
    jalr    $t9
    move    $a0, $v0
    li      $v0, 1
    syscall
    li      $v0, 10
    syscall

get_tr:
    li      $t8, M_VAL
    andi    $t8, $t8, 1
    beqz    $t8, tr_even
    li      $v0, 15
    sub     $v0, $v0, $a0
    jr      $ra
tr_even:
    addi    $v0, $a0, 8
    jr      $ra

enc_r:
    sll     $v0, $a0, 21
    sll     $t8, $a1, 16
    or      $v0, $v0, $t8
    sll     $t8, $a2, 11
    or      $v0, $v0, $t8
    andi    $t8, $a3, 0x3F
    or      $v0, $v0, $t8
    jr      $ra

enc_i:
    sll     $v0, $a0, 26
    sll     $t8, $a1, 21
    or      $v0, $v0, $t8
    sll     $t8, $a2, 16
    or      $v0, $v0, $t8
    andi    $t8, $a3, 0xFFFF
    or      $v0, $v0, $t8
    jr      $ra

emit:
    sw      $a0, 0($s0)
    addi    $s0, $s0, 4
    jr      $ra

gen_const:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)
    move    $a0, $s1
    jal     get_tr
    li      $a0, 8
    li      $a1, 0
    move    $a2, $v0
    lw      $a3, 0($sp)
    jal     enc_i
    move    $a0, $v0
    jal     emit
    addi    $s1, $s1, 1
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra

gen_var:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)
    move    $a0, $s1
    jal     get_tr
    li      $a0, 35
    li      $a1, 4
    move    $a2, $v0
    lw      $a3, 0($sp)
    sll     $a3, $a3, 2
    jal     enc_i
    move    $a0, $v0
    jal     emit
    addi    $s1, $s1, 1
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra

gen_op:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)
    addi    $a0, $s1, -2
    jal     get_tr
    move    $t0, $v0
    addi    $a0, $s1, -1
    jal     get_tr
    move    $t1, $v0
    lw      $t2, 0($sp)
    li      $a3, 0x20
    beq     $t2, '+', op_go
    li      $a3, 0x22
    beq     $t2, '-', op_go
    li      $a3, OP_FUNCT
    li      $t3, M_VAL
    beq     $t3, 4, op_swap
    beq     $t3, 9, op_swap
    j       op_noswap
op_swap:
    move    $a0, $t1
    move    $a1, $t0
    j       op_enc
op_noswap:
    move    $a0, $t0
    move    $a1, $t1
    j       op_enc
op_go:
    move    $a0, $t0
    move    $a1, $t1
op_enc:
    move    $a2, $t0
    jal     enc_r
    move    $a0, $v0
    jal     emit
    addi    $s1, $s1, -1
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra

gen_end:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)
    li      $a0, 0
    jal     get_tr
    move    $t0, $v0
    li      $a0, 43
    li      $a1, 4
    move    $a2, $t0
    lw      $a3, 0($sp)
    sll     $a3, $a3, 2
    jal     enc_i
    move    $a0, $v0
    jal     emit
    move    $a0, $t0
    li      $a1, 0
    li      $a2, 2
    li      $a3, 0x20
    jal     enc_r
    move    $a0, $v0
    jal     emit
    li      $a0, 31
    li      $a1, 0
    li      $a2, 0
    li      $a3, 0x08
    jal     enc_r
    move    $a0, $v0
    jal     emit
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra
