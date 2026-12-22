# ============================================================
# Giai đoạn 1: Bộ sinh mã cho biểu thức e = a + (b - 3)
# Các thanh ghi dành riêng toàn cục:
#   $s0 : con trỏ ghi hiện tại trong vùng đệm code
#   $s1 : d (số thanh ghi tạm đang hoạt động trên ngăn xếp thanh ghi)
# ============================================================

.eqv M_VAL    2
.eqv OP_FUNCT 0x26

.data
vars:   .word 12, 25, 3, 98, 0, 0, 0, 0   # a=12, b=25, c=3, d=98, e..h=0
code:   .space 512                        # Vùng đệm chứa mã máy được sinh ra
nl:     .asciiz "\n"

.text
.globl main

# ------------------------------------------------------------
# main: sinh mã cho e = a + (b - 3), in mã máy hexa và chạy thử
# ------------------------------------------------------------
main:
    la      $s0, code           # s0 = địa chỉ bắt đầu vùng code
    li      $s1, 0              # d = 0

    # Sinh mã cho e = a + (b - 3)
    li      $a0, 0
    jal     gen_var             # nạp a (vars[0])
    li      $a0, 1
    jal     gen_var             # nạp b (vars[1])
    li      $a0, 3
    jal     gen_const           # nạp hằng số 3
    li      $a0, '-'
    jal     gen_op              # b - 3
    li      $a0, '+'
    jal     gen_op              # a + (b - 3)
    li      $a0, 4
    jal     gen_end             # lưu kết quả vào e (vars[4]), trả về $v0, jr $ra

    # In từng lệnh mã máy 32-bit dạng hexa
    la      $t0, code
p_loop:
    beq     $t0, $s0, p_done    # dừng khi duyệt hết vùng code đã sinh
    lw      $a0, 0($t0)
    li      $v0, 34             # syscall 34: in số nguyên dạng hexa
    syscall
    la      $a0, nl
    li      $v0, 4              # in xuống dòng
    syscall
    addi    $t0, $t0, 4
    j       p_loop

    # Thực thi đoạn mã vừa sinh trong .data (cần bật Self-modifying code)
p_done:
    la      $a0, vars           # truyền địa chỉ mảng biến vào $a0
    la      $t9, code
    jalr    $t9                 # nhảy vào chạy code đã sinh
    move    $a0, $v0
    li      $v0, 1              # in kết quả số nguyên (a + 22)
    syscall
    li      $v0, 10             # thoát chương trình
    syscall

# ------------------------------------------------------------
# get_tr: lấy số hiệu thanh ghi tạm TR(d) theo M_VAL
# Tham số:      $a0 = chỉ số ngăn xếp thanh ghi d (0..7)
# Giá trị trả:  $v0 = số hiệu thanh ghi MIPS ($t0..$t7: 8..15)
# Làm bẩn:      $t8
# ------------------------------------------------------------
get_tr:
    li      $t8, M_VAL
    andi    $t8, $t8, 1         # kiểm tra M_VAL chẵn hay lẻ
    beqz    $t8, tr_even
    li      $v0, 15             # M_VAL lẻ: TR(d) = 15 - d
    sub     $v0, $v0, $a0
    jr      $ra
tr_even:
    addi    $v0, $a0, 8         # M_VAL chẵn: TR(d) = 8 + d
    jr      $ra

# ------------------------------------------------------------
# enc_r: mã hóa lệnh định dạng R (op=0, shamt=0)
# Tham số:      $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Giá trị trả:  $v0 = mã máy 32-bit định dạng R
# Làm bẩn:      $t8
# ------------------------------------------------------------
enc_r:
    sll     $v0, $a0, 21        # rs -> các bit [25:21]
    sll     $t8, $a1, 16        # rt -> các bit [20:16]
    or      $v0, $v0, $t8
    sll     $t8, $a2, 11        # rd -> các bit [15:11]
    or      $v0, $v0, $t8
    andi    $t8, $a3, 0x3F      # funct -> các bit [5:0]
    or      $v0, $v0, $t8
    jr      $ra

# ------------------------------------------------------------
# enc_i: mã hóa lệnh định dạng I
# Tham số:      $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate (có thể âm)
# Giá trị trả:  $v0 = mã máy 32-bit định dạng I
# Làm bẩn:      $t8
# ------------------------------------------------------------
enc_i:
    sll     $v0, $a0, 26        # op -> các bit [31:26]
    sll     $t8, $a1, 21        # rs -> các bit [25:21]
    or      $v0, $v0, $t8
    sll     $t8, $a2, 16        # rt -> các bit [20:16]
    or      $v0, $v0, $t8
    andi    $t8, $a3, 0xFFFF    # lọc 16 bit thấp cho imm (tránh tràn bit 1 khi âm)
    or      $v0, $v0, $t8
    jr      $ra

# ------------------------------------------------------------
# emit: ghi 1 lệnh mã máy 32-bit vào vùng code và tăng con trỏ $s0
# Tham số:      $a0 = mã máy 32-bit
# Giá trị trả:  không có
# Làm bẩn:      $s0 (tăng 4)
# ------------------------------------------------------------
emit:
    sw      $a0, 0($s0)
    addi    $s0, $s0, 4
    jr      $ra

# ------------------------------------------------------------
# gen_const: sinh lệnh addi TR(d), $zero, n
# Tham số:      $a0 = hằng số n
# Giá trị trả:  không có
# Làm bẩn:      $a0-$a3, $v0, $t8, $s0, $s1 (d = d + 1)
# ------------------------------------------------------------
gen_const:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)         # lưu hằng số n

    move    $a0, $s1
    jal     get_tr              # lấy thanh ghi đích TR(d)

    li      $a0, 8              # op = addi
    li      $a1, 0              # rs = $zero
    move    $a2, $v0            # rt = TR(d)
    lw      $a3, 0($sp)         # imm = n
    jal     enc_i

    move    $a0, $v0
    jal     emit

    addi    $s1, $s1, 1         # d = d + 1
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra

# ------------------------------------------------------------
# gen_var: sinh lệnh lw TR(d), 4*k($a0)
# Tham số:      $a0 = chỉ số biến k (0..7)
# Giá trị trả:  không có
# Làm bẩn:      $a0-$a3, $v0, $t8, $s0, $s1 (d = d + 1)
# ------------------------------------------------------------
gen_var:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)         # lưu chỉ số biến k

    move    $a0, $s1
    jal     get_tr              # lấy thanh ghi đích TR(d)

    li      $a0, 35             # op = lw
    li      $a1, 4              # rs = $a0 (địa chỉ cơ sở của vars)
    move    $a2, $v0            # rt = TR(d)
    lw      $a3, 0($sp)
    sll     $a3, $a3, 2         # offset = 4 * k
    jal     enc_i

    move    $a0, $v0
    jal     emit

    addi    $s1, $s1, 1         # d = d + 1
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra

# ------------------------------------------------------------
# gen_op: sinh lệnh tính TR(d-2) = TR(d-2) op TR(d-1)
# Tham số:      $a0 = ký tự phép toán ('+', '-', hoặc toán tử OP_FUNCT)
# Giá trị trả:  không có
# Làm bẩn:      $a0-$a3, $v0, $t0-$t3, $t8, $s0, $s1 (d = d - 1)
# ------------------------------------------------------------
gen_op:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)         # lưu ký tự phép toán

    addi    $a0, $s1, -2
    jal     get_tr
    move    $t0, $v0            # $t0 = TR(d-2)

    addi    $a0, $s1, -1
    jal     get_tr
    move    $t1, $v0            # $t1 = TR(d-1)

    lw      $t2, 0($sp)
    li      $a3, 0x20           # funct = add
    beq     $t2, '+', op_go
    li      $a3, 0x22           # funct = sub
    beq     $t2, '-', op_go

    li      $a3, OP_FUNCT       # phép toán mở rộng theo M_VAL
    li      $t3, M_VAL
    beq     $t3, 4, op_swap     # trường hợp cần đảo thứ tự toán hạng
    beq     $t3, 9, op_swap
    j       op_noswap
op_swap:
    move    $a0, $t1            # rs = TR(d-1)
    move    $a1, $t0            # rt = TR(d-2)
    j       op_enc
op_noswap:
    move    $a0, $t0            # rs = TR(d-2)
    move    $a1, $t1            # rt = TR(d-1)
    j       op_enc
op_go:
    move    $a0, $t0            # rs = TR(d-2)
    move    $a1, $t1            # rt = TR(d-1)
op_enc:
    move    $a2, $t0            # rd = TR(d-2)
    jal     enc_r

    move    $a0, $v0
    jal     emit

    addi    $s1, $s1, -1        # d = d - 1
    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra

# ------------------------------------------------------------
# gen_end: sinh 3 lệnh kết thúc: sw TR(0), 4k($a0); add $v0, TR(0), $zero; jr $ra
# Tham số:      $a0 = chỉ số biến đích k (0..7)
# Giá trị trả:  không có
# Làm bẩn:      $a0-$a3, $v0, $t0, $t8, $s0
# ------------------------------------------------------------
gen_end:
    addi    $sp, $sp, -8
    sw      $ra, 4($sp)
    sw      $a0, 0($sp)         # lưu chỉ số biến đích k

    li      $a0, 0
    jal     get_tr
    move    $t0, $v0            # $t0 = TR(0)

    # 1. sw TR(0), 4*k($a0)
    li      $a0, 43             # op = sw
    li      $a1, 4              # rs = $a0
    move    $a2, $t0            # rt = TR(0)
    lw      $a3, 0($sp)
    sll     $a3, $a3, 2         # offset = 4 * k
    jal     enc_i
    move    $a0, $v0
    jal     emit

    # 2. add $v0, TR(0), $zero
    move    $a0, $t0            # rs = TR(0)
    li      $a1, 0              # rt = $zero
    li      $a2, 2              # rd = $v0
    li      $a3, 0x20           # funct = add
    jal     enc_r
    move    $a0, $v0
    jal     emit

    # 3. jr $ra
    li      $a0, 31             # rs = $ra
    li      $a1, 0              # rt = 0
    li      $a2, 0              # rd = 0
    li      $a3, 0x08           # funct = jr
    jal     enc_r
    move    $a0, $v0
    jal     emit

    lw      $ra, 4($sp)
    addi    $sp, $sp, 8
    jr      $ra
