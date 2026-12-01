# Directed instruction test. Signature at RAM address 0x1000 is 0x600D.
start:
    ori $s0, $zero, 0x1000
    addi $t0, $zero, -1
    addi $t1, $zero, 7
    add $t2, $t0, $t1
    addi $t3, $zero, 6
    bne $t2, $t3, fail
    and $t2, $t0, $t1
    bne $t2, $t1, fail
    ori $t3, $zero, 0xFF00
    or $t2, $t3, $t1
    ori $t4, $zero, 0xFF07
    bne $t2, $t4, fail
    xor $t2, $t2, $t4
    bne $t2, $zero, fail
    andi $t2, $t0, 0x8000
    ori $t4, $zero, 0x8000
    bne $t2, $t4, fail
    sll $t2, $t1, 4
    addi $t4, $zero, 112
    bne $t2, $t4, fail
    srl $t2, $t0, 31
    addi $t4, $zero, 1
    bne $t2, $t4, fail
    sll $t5, $t4, 31
    srl $t6, $t0, 1
    slt $t2, $t5, $t6
    bne $t2, $t4, fail
    slt $t2, $t6, $t5
    bne $t2, $zero, fail
    addi $zero, $zero, 1
    bne $zero, $t2, fail
    addi $t2, $zero, 3
backward:
    addi $t2, $t2, -1
    bne $t2, $zero, backward
    beq $t2, $zero, forward
    j fail
forward:
    beq $t1, $zero, fail
    j memory_test
    j fail
memory_test:
    ori $t0, $zero, 0x89AB
    sll $t0, $t0, 16
    ori $t0, $t0, 0xCDEF
    sw $t0, 4($s0)
    lw $t1, 4($s0)
    bne $t0, $t1, fail
    lbu $t1, 4($s0)
    ori $t2, $zero, 0xEF
    bne $t1, $t2, fail
    lbu $t1, 5($s0)
    ori $t2, $zero, 0xCD
    bne $t1, $t2, fail
    lbu $t1, 6($s0)
    ori $t2, $zero, 0xAB
    bne $t1, $t2, fail
    lbu $t1, 7($s0)
    ori $t2, $zero, 0x89
    bne $t1, $t2, fail
    addi $s1, $s0, 8
    lw $t1, -4($s1)
    bne $t0, $t1, fail
    ori $t0, $zero, 0x600D
    sw $t0, 0($s0)
done:
    j done
fail:
    ori $t0, $zero, 0xBAD
    sw $t0, 0($s0)
    j fail
