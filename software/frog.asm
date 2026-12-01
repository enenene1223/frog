# Seven-cell game. Real Weihai MIPS instructions, no delay slots.
# 0 empty, 1 right-facing, 2 left-facing. Leftmost cell is index zero.
start:
    ori $s0, $zero, 0x1000
    ori $s1, $zero, 0xFFFC
    ori $s2, $zero, 0xFFF4
    ori $s3, $zero, 0xFF00
    ori $s4, $zero, 0xFF08
restart:
    addi $t0, $zero, 1
    sw $t0, 0($s0)
    sw $t0, 4($s0)
    sw $t0, 8($s0)
    sw $zero, 12($s0)
    addi $t0, $zero, 2
    sw $t0, 16($s0)
    sw $t0, 20($s0)
    sw $t0, 24($s0)
    ori $t0, $zero, 0x2A15
    sw $t0, 0($s3)
    sw $zero, 0($s4)
    addi $s6, $zero, 0
wait_release:
    lbu $t0, 0($s2)
    bne $t0, $zero, wait_release
    lbu $s5, 0($s1)
poll:
    lbu $t0, 0($s2)
    bne $t0, $zero, restart
    bne $s6, $zero, poll
    lbu $t1, 0($s1)
    xor $t2, $t1, $s5
    add $s5, $t1, $zero
    beq $t2, $zero, poll
    addi $t3, $t2, -1
    and $t3, $t2, $t3
    bne $t3, $zero, poll
    addi $t0, $zero, 0
find_cell:
    andi $t3, $t2, 1
    bne $t3, $zero, found_cell
    srl $t2, $t2, 1
    addi $t0, $t0, 1
    j find_cell
found_cell:
    sll $t4, $t0, 2
    add $t4, $s0, $t4
    lw $t3, 0($t4)
    beq $t3, $zero, poll
    addi $t5, $zero, 1
    beq $t3, $t5, direction_ready
    addi $t5, $zero, -1
direction_ready:
    add $t6, $t0, $t5
    slt $a0, $t6, $zero
    bne $a0, $zero, poll
    addi $t9, $zero, 7
    slt $a0, $t6, $t9
    beq $a0, $zero, poll
    sll $t7, $t6, 2
    add $t7, $s0, $t7
    lw $t8, 0($t7)
    beq $t8, $zero, move
    add $t6, $t6, $t5
    slt $a0, $t6, $zero
    bne $a0, $zero, poll
    slt $a0, $t6, $t9
    beq $a0, $zero, poll
    sll $t7, $t6, 2
    add $t7, $s0, $t7
    lw $t8, 0($t7)
    bne $t8, $zero, poll
move:
    sw $zero, 0($t4)
    sw $t3, 0($t7)
    addi $t0, $zero, 6
    addi $t1, $zero, 0
pack_led:
    sll $t2, $t0, 2
    add $t2, $s0, $t2
    lw $t3, 0($t2)
    sll $t1, $t1, 2
    or $t1, $t1, $t3
    addi $t0, $t0, -1
    slt $t2, $t0, $zero
    beq $t2, $zero, pack_led
    sw $t1, 0($s3)
    addi $t1, $zero, 2
    lw $t0, 0($s0)
    bne $t0, $t1, poll
    lw $t0, 4($s0)
    bne $t0, $t1, poll
    lw $t0, 8($s0)
    bne $t0, $t1, poll
    lw $t0, 12($s0)
    bne $t0, $zero, poll
    addi $t1, $zero, 1
    lw $t0, 16($s0)
    bne $t0, $t1, poll
    lw $t0, 20($s0)
    bne $t0, $t1, poll
    lw $t0, 24($s0)
    bne $t0, $t1, poll
    addi $s6, $zero, 1
    sw $s6, 0($s4)
    j poll
