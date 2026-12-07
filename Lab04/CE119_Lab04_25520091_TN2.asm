.data
# N = 25520091 (0x018567DB), -N = 0xFE7A9825
test_pairs_tn2:
    .word 0xFFFFFFFF, 0xFFFFFFFF
    .word 0x80000000, 0x80000000
    .word 0x7FFFFFFF, 0x80000000
    .word 25520091,   25520091
    .word 0xFE7A9825, 25520091

.text
.globl main

main:
    la   $s0, test_pairs_tn2
    li   $s1, 0
    li   $s2, 5

loop_tn2:
    beq  $s1, $s2, exit_tn2
    sll  $t0, $s1, 3
    addu $t0, $s0, $t0
    lw   $s3, 0($t0)            # A
    lw   $s4, 4($t0)            # B

    # 1. multu_sw (in cao : thap)
    move $a0, $s3
    move $a1, $s4
    jal  multu_sw
    move $a0, $v1
    move $a1, $v0
    jal  print_pair

    # 2. multu phan cung
    multu $s3, $s4
    mfhi $a0
    mflo $a1
    jal  print_pair

    # 3. mult_sw (in cao : thap)
    move $a0, $s3
    move $a1, $s4
    jal  mult_sw
    move $a0, $v1
    move $a1, $v0
    jal  print_pair

    # 4. mult phan cung
    mult $s3, $s4
    mfhi $a0
    mflo $a1
    jal  print_pair

    addiu $s1, $s1, 1
    j    loop_tn2

exit_tn2:
    li   $v0, 10
    syscall

multu_sw:
    move $v0, $zero             # prod_lo = 0
    move $v1, $zero             # prod_hi = 0
    move $t0, $zero             # mcand_hi = 0 ($a0 = mcand_lo)
    li   $t1, 32                # dem 32 vong

multu_loop:
    andi $t2, $a1, 1            # bit 0 cua so nhan
    beq  $t2, $zero, multu_shift

    # prod += mcand (64 bit)
    addu $v0, $v0, $a0
    sltu $t3, $v0, $a0          # carry tu low sang high
    addu $v1, $v1, $t0
    addu $v1, $v1, $t3

multu_shift:
    # dich trai mcand 64 bit 1 bit
    srl  $t2, $a0, 31           # bit 31 cua mcand_lo
    sll  $a0, $a0, 1
    sll  $t0, $t0, 1
    or   $t0, $t0, $t2

    # dich phai multiplier 1 bit
    srl  $a1, $a1, 1

    addiu $t1, $t1, -1
    bne  $t1, $zero, multu_loop
    jr   $ra

mult_sw:
    addiu $sp, $sp, -16
    sw   $ra, 12($sp)
    sw   $s0, 8($sp)
    sw   $s1, 4($sp)
    sw   $s2, 0($sp)

    xor  $s2, $a0, $a1          # bit 31 la dau cua tich

    # |A|
    srl  $t0, $a0, 31
    beq  $t0, $zero, abs_a_done
    subu $a0, $zero, $a0
abs_a_done:

    # |B|
    srl  $t1, $a1, 31
    beq  $t1, $zero, abs_b_done
    subu $a1, $zero, $a1
abs_b_done:

    jal  multu_sw
    move $s0, $v0              # low
    move $s1, $v1              # high

    srl  $s2, $s2, 31
    beq  $s2, $zero, mult_done

    # Doi dau tich 64 bit: (~hi, ~lo) + 1
    nor  $s0, $s0, $zero
    nor  $s1, $s1, $zero
    li   $t0, 1
    addu $s0, $s0, $t0
    sltu $t1, $s0, $t0
    addu $s1, $s1, $t1

mult_done:
    move $v0, $s0
    move $v1, $s1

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
