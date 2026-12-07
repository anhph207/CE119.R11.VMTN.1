.data
# 5 cap (A, B) theo Bang 5, dong cuoi la P(1) = (0xFFFFFFF0, 0x00000020)
pairs_tn1:
    .word 0x7FFFFFFF, 0x00000001
    .word 0xFFFFFFFF, 0x00000001
    .word 0x80000000, 0x80000000
    .word 0x00000001, 0x00000002
    .word 0xFFFFFFF0, 0x00000020

msg_step12:
    .asciiz "--- Buoc 1.2: Kiem tra addu vs add ---\n"
msg_step13:
    .asciiz "--- Buoc 1.3: add_flags (tong, C + 2V) ---\n"
msg_addu1:
    .asciiz "addu cap 1 ($t2): "
msg_addu2:
    .asciiz "addu cap 2 ($t2): "
msg_add2:
    .asciiz "add  cap 2 ($t2): "
msg_add1:
    .asciiz "add  cap 1 ($t2 - se gay overflow): "
nl:
    .asciiz "\n"

.text
.globl main

main:
    # --- Buoc 1.2: addu va add voi cap 1 va cap 2 ---
    li   $v0, 4
    la   $a0, msg_step12
    syscall

    # addu cap 1: 0x7FFFFFFF + 0x00000001
    lui  $t0, 0x7FFF
    ori  $t0, $t0, 0xFFFF
    li   $t1, 1
    addu $t2, $t0, $t1
    li   $v0, 4
    la   $a0, msg_addu1
    syscall
    move $a0, $t2
    li   $v0, 34
    syscall
    li   $v0, 4
    la   $a0, nl
    syscall

    # addu cap 2: 0xFFFFFFFF + 0x00000001
    lui  $t0, 0xFFFF
    ori  $t0, $t0, 0xFFFF
    li   $t1, 1
    addu $t2, $t0, $t1
    li   $v0, 4
    la   $a0, msg_addu2
    syscall
    move $a0, $t2
    li   $v0, 34
    syscall
    li   $v0, 4
    la   $a0, nl
    syscall

    # add cap 2: 0xFFFFFFFF + 0x00000001 (khong tran co dau)
    lui  $t0, 0xFFFF
    ori  $t0, $t0, 0xFFFF
    li   $t1, 1
    add  $t2, $t0, $t1
    li   $v0, 4
    la   $a0, msg_add2
    syscall
    move $a0, $t2
    li   $v0, 34
    syscall
    li   $v0, 4
    la   $a0, nl
    syscall

    # --- Buoc 1.3: Chay add_flags cho 5 cap ---
    li   $v0, 4
    la   $a0, msg_step13
    syscall

    la   $s0, pairs_tn1
    li   $s1, 0                   # i = 0
    li   $s2, 5

loop_tn1:
    beq  $s1, $s2, run_add_overflow
    sll  $t3, $s1, 3
    addu $t3, $s0, $t3
    lw   $a0, 0($t3)
    lw   $a1, 4($t3)
    jal  add_flags

    move $a0, $v0
    move $a1, $v1
    jal  print_pair

    addiu $s1, $s1, 1
    j    loop_tn1

run_add_overflow:
    # Neu muon kiem tra ngoai le add tren cap 1, bo chu thich 3 dong duoi:
    # lui  $t0, 0x7FFF
    # ori  $t0, $t0, 0xFFFF
    # add  $t2, $t0, 1

    li   $v0, 10
    syscall

add_flags:
    addu $v0, $a0, $a1
    sltu $t0, $v0, $a0
    xor  $t1, $a0, $a1
    nor  $t1, $t1, $zero
    xor  $t2, $v0, $a0
    and  $t1, $t1, $t2
    srl  $t1, $t1, 31
    sll  $t1, $t1, 1
    or   $v1, $t0, $t1
    jr   $ra

print_pair:
    move $t9, $a1
    li   $v0, 34
    syscall
    li   $a0, 32
    li   $v0, 11
    syscall
    move $a0, $t9
    li   $v0, 34
    syscall
    li   $a0, 10
    li   $v0, 11
    syscall
    jr   $ra
