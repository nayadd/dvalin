package tests
import "core:testing"
import gb ".."

Carry_Case :: struct { a, b, f_before, result, f_after: u8 }

// Runs a single opcode with A, B and F already set.
check_op :: proc(t: ^testing.T, op: u8, c: Carry_Case) {
	prog := [?]u8{op}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cpu.r.a = c.a
	cpu.r.b = c.b
	cpu.r.f = transmute(gb.Flags)c.f_before
	cyc := gb.step(&cpu)
	f := transmute(u8)cpu.r.f
	carry := (c.f_before >> 4) & 1
	testing.expectf(t, cpu.r.a == c.result, "A=%02X B=%02X C=%d: expected A=%02X, got %02X", c.a, c.b, carry, c.result, cpu.r.a)
	testing.expectf(t, f == c.f_after, "A=%02X B=%02X C=%d: expected ZNHC=%04b, got %04b", c.a, c.b, carry, c.f_after >> 4, f >> 4)
	testing.expect_value(t, cyc, 4)
}

@(test)
and_op :: proc(t: ^testing.T) {
	check_op(t, 0xA0, {0xCC, 0xAA, 0xF0, 0x88, 0x20}) // H, and clears the rest
	check_op(t, 0xA0, {0xF0, 0x0F, 0x00, 0x00, 0xA0}) // Z H
}

@(test)
xor_op :: proc(t: ^testing.T) {
	check_op(t, 0xA8, {0xCC, 0xAA, 0xF0, 0x66, 0x00})
	check_op(t, 0xA8, {0x5A, 0x5A, 0x00, 0x00, 0x80}) // Z
}

@(test)
or_op :: proc(t: ^testing.T) {
	check_op(t, 0xB0, {0xCC, 0x22, 0xF0, 0xEE, 0x00})
	check_op(t, 0xB0, {0x00, 0x00, 0x00, 0x00, 0x80}) // Z
}

@(test)
adc_op :: proc(t: ^testing.T) {
	check_op(t, 0x88, {0x12, 0x34, 0x00, 0x46, 0x00}) // no carry in: same as ADD
	check_op(t, 0x88, {0x12, 0x34, 0x10, 0x47, 0x00}) // carry in, then cleared
	check_op(t, 0x88, {0x0F, 0x00, 0x10, 0x10, 0x20}) // the carry causes H
	check_op(t, 0x88, {0xF0, 0x20, 0x10, 0x11, 0x10}) // C
	check_op(t, 0x88, {0x00, 0xFF, 0x10, 0x00, 0xB0}) // the trap: Z H C
}

@(test)
sbc_op :: proc(t: ^testing.T) {
	check_op(t, 0x98, {0x46, 0x12, 0x00, 0x34, 0x40}) // no carry in: same as SUB
	check_op(t, 0x98, {0x46, 0x12, 0x10, 0x33, 0x40}) // carry in, then cleared
	check_op(t, 0x98, {0x10, 0x0F, 0x10, 0x00, 0xE0}) // Z N H
	check_op(t, 0x98, {0x05, 0x05, 0x10, 0xFF, 0x70}) // the carry causes H and C
	check_op(t, 0x98, {0x00, 0xFF, 0x10, 0x00, 0xF0}) // the trap: Z N H C
}

@(test)
sixteen_bit_maths :: proc(t: ^testing.T) {
	// DE = 12FF + 0101, low byte first
	add := [?]u8{0x3E, 0xFF, 0x06, 0x01, 0x80, 0x5F, 0x3E, 0x12, 0x06, 0x01, 0x88, 0x57}
	b1: gb.Bus
	cpu1, _ := run(&b1, add[:], 8)
	testing.expect_value(t, gb.get_de(&cpu1.r), 0x1400)

	// DE = 1200 - 0001, low byte first
	sub := [?]u8{0x3E, 0x00, 0x06, 0x01, 0x90, 0x5F, 0x3E, 0x12, 0x06, 0x00, 0x98, 0x57}
	b2: gb.Bus
	cpu2, _ := run(&b2, sub[:], 8)
	testing.expect_value(t, gb.get_de(&cpu2.r), 0x11FF)
}

@(test)
whole_alu_block_is_covered :: proc(t: ^testing.T) {
	prog: [64]u8
	for &op, i in prog do op = u8(0x80 + i)
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 64)
	testing.expect_value(t, cpu.r.pc, 64)
	testing.expect_value(t, cyc, 56*4 + 8*8)
}