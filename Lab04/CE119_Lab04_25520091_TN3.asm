.data
div_pairs:
    .word 100,        7
    .word 0xFFFFFFFF, 10
    .word 7,          10
    .word 25520091,   10
    .word 12345,      0

utoa_vals:
    .word 0
    .word 7
    .word 10
    .word 4294967295
    .word 25520091
    .word 1000000001            # 1000000000 + d (d = 1)

buf:
    .space 16

msg_32:
    .asciiz "--- Buoc 3.2: divu_sw vs divu ---\n"
msg_33:
    .asciiz "--- Buoc 3.3: utoa ---\n"
slash:
    .asciiz " / "
nl:
    .asciiz "\n"

.text
.globl main

main:
    # --- Buoc 3.2 ---
    li   $v0, 4
    la   $a0, msg_32
    syscall

    la   $s0, div_pairs
    li   $s1, 0
    li   $s2, 5

loop_32:
    beq  $s1, $s2, run_33
    sll  $t0, $s1, 3
    addu $t0, $s0, $t0
    lw   $s3, 0($t0)
    lw   $s4, 4($t0)

    move $a0, $s3
    move $a1, $s4
    jal  divu_sw
    move $a0, $v0
    move $a1, $v1
    jal  print_pair

    beq  $s4, $zero, skip_hw_div
    divu $s3, $s4
    mflo $a0
    mfhi $a1
    jal  print_pair
skip_hw_div:
    addiu $s1, $s1, 1
    j    loop_32

run_33:
    # --- Buoc 3.3 ---
    li   $v0, 4
    la   $a0, msg_33
    syscall

    la   $s0, utoa_vals
    li   $s1, 0
    li   $s2, 6

loop_33:
    beq  $s1, $s2, exit_33
    sll  $t0, $s1, 2
    addu $t0, $s0, $t0
    lw   $s3, 0($t0)

    move $a0, $s3
    la   $a1, buf
    jal  utoa

    # In chuoi
    li   $v0, 4
    la   $a0, buf
    syscall

    # In " / "
    li   $v0, 4
    la   $a0, slash
    syscall

    # In lai gia tri bang syscall 36
    move $a0, $s3
    li   $v0, 36
    syscall

    # Xuong dong
    li   $v0, 4
    la   $a0, nl
    syscall

    addiu $s1, $s1, 1
    j    loop_33

exit_33:
    li   $v0, 10
    syscall

divu_sw:
    bne  $a1, $zero, div_start
    li   $v0, -1                # 0xFFFFFFFF
    move $v1, $a0
    jr   $ra

div_start:
    move $v0, $zero             # thuong = 0
    move $v1, $a0             # rem_lo = dividend
    move $t0, $zero             # rem_hi = 0
    move $t1, $a1             # div_hi = divisor
    move $t2, $zero             # div_lo = 0
    li   $t3, 33                # 33 buoc

div_loop:
    # Kiem tra (div_hi, div_lo) <= (rem_hi, rem_lo)
    sltu $t4, $t0, $t1          # rem_hi < div_hi ?
    bne  $t4, $zero, div_no_sub
    bne  $t0, $t1, div_do_sub   # rem_hi > div_hi -> <= dung
    sltu $t4, $v1, $t2          # rem_lo < div_lo ?
    bne  $t4, $zero, div_no_sub

div_do_sub:
    sltu $t4, $v1, $t2          # muon 1 bit tu rem_hi neu rem_lo < div_lo
    subu $v1, $v1, $t2
    subu $t0, $t0, $t1
    subu $t0, $t0, $t4
    sll  $v0, $v0, 1
    ori  $v0, $v0, 1
    j    div_shift

div_no_sub:
    sll  $v0, $v0, 1

div_shift:
    # Dich phai divisor 64 bit 1 bit
    sll  $t4, $t1, 31           # bit 0 cua div_hi -> bit 31 cua div_lo
    srl  $t1, $t1, 1
    srl  $t2, $t2, 1
    or   $t2, $t2, $t4

    addiu $t3, $t3, -1
    bne  $t3, $zero, div_loop
    jr   $ra

rev_range:
    addu $t0, $a0, $a1          # p_left
    addu $t1, $a0, $a2          # p_right
rev_loop:
    bge  $t0, $t1, rev_done
    lbu  $t2, 0($t0)
    lbu  $t3, 0($t1)
    sb   $t3, 0($t0)
    sb   $t2, 0($t1)
    addiu $t0, $t0, 1
    addiu $t1, $t1, -1
    j    rev_loop
rev_done:
    jr   $ra

utoa:
    addiu $sp, $sp, -16
    sw   $ra, 12($sp)
    sw   $s0, 8($sp)
    sw   $s1, 4($sp)
    sw   $s2, 0($sp)

    move $s0, $a0               # val
    move $s1, $a1               # buf
    li   $s2, 0                 # count = 0

    bne  $s0, $zero, utoa_loop
    li   $t0, 48                # '0'
    sb   $t0, 0($s1)
    sb   $zero, 1($s1)
    li   $v0, 1
    j    utoa_end

utoa_loop:
    beq  $s0, $zero, utoa_rev
    move $a0, $s0
    li   $a1, 10
    jal  divu_sw
    move $s0, $v0               # val = val / 10
    addiu $t0, $v1, 48          # '0' + rem
    addu $t1, $s1, $s2
    sb   $t0, 0($t1)
    addiu $s2, $s2, 1
    j    utoa_loop

utoa_rev:
    addu $t0, $s1, $s2
    sb   $zero, 0($t0)          # null terminator
    move $a0, $s1
    li   $a1, 0
    addiu $a2, $s2, -1
    jal  rev_range
    move $v0, $s2

utoa_end:
    lw   $s2, 0($sp)
    lw   $s1, 4($sp)
    lw   $s0, 8($sp)
    lw   $ra, 12($sp)
    addiu $sp, $sp, 16
    jr   $ra

utoa_hw:
    addiu $sp, $sp, -16
    sw   $ra, 12($sp)
    sw   $s0, 8($sp)
    sw   $s1, 4($sp)
    sw   $s2, 0($sp)

    move $s0, $a0
    move $s1, $a1
    li   $s2, 0
    li   $t2, 10

    bne  $s0, $zero, utoa_hw_loop
    li   $t0, 48
    sb   $t0, 0($s1)
    sb   $zero, 1($s1)
    li   $v0, 1
    j    utoa_hw_end

utoa_hw_loop:
    beq  $s0, $zero, utoa_hw_rev
    divu $s0, $t2
    mflo $s0
    mfhi $t0
    addiu $t0, $t0, 48
    addu $t1, $s1, $s2
    sb   $t0, 0($t1)
    addiu $s2, $s2, 1
    j    utoa_hw_loop

utoa_hw_rev:
    addu $t0, $s1, $s2
    sb   $zero, 0($t0)
    move $a0, $s1
    li   $a1, 0
    addiu $a2, $s2, -1
    jal  rev_range
    move $v0, $s2

utoa_hw_end:
    lw   $s2, 0($sp)
    lw   $s1, 4($sp)
    lw   $s0, 8($sp)
    lw   $ra, 12($sp)
    addiu $sp, $sp, 16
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
