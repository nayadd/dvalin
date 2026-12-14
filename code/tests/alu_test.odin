package tests
import "core:testing"
import gb ".."

Alu_Case :: struct { a, v, result, f: u8 }

// Runs: LD A,a   LD B,v   op
check_alu :: proc(t: ^testing.T, op: u8, c: Alu_Case) {
	prog := [?]u8{0x3E, c.a, 0x06, c.v, op}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	f := transmute(u8)cpu.r.f
	testing.expectf(t, cpu.r.a == c.result, "A=%02X B=%02X: expected A=%02X, got %02X", c.a, c.v, c.result, cpu.r.a)
	testing.expectf(t, f == c.f, "A=%02X B=%02X: expected ZNHC=%04b, got %04b", c.a, c.v, c.f >> 4, f >> 4)
	testing.expect_value(t, cyc, 8 + 8 + 4)
}

@(test)
add_sets_flags :: proc(t: ^testing.T) {
	check_alu(t, 0x80, {0x12, 0x34, 0x46, 0x00}) // no flags
	check_alu(t, 0x80, {0x0F, 0x01, 0x10, 0x20}) // H
	check_alu(t, 0x80, {0xF0, 0x20, 0x10, 0x10}) // C
	check_alu(t, 0x80, {0x80, 0x80, 0x00, 0x90}) // Z C
	check_alu(t, 0x80, {0xFF, 0x01, 0x00, 0xB0}) // Z H C
}

@(test)
cp_sets_flags_and_keeps_a :: proc(t: ^testing.T) {
	check_alu(t, 0xB8, {0x46, 0x12, 0x46, 0x40}) // N
	check_alu(t, 0xB8, {0x05, 0x05, 0x05, 0xC0}) // Z N
	check_alu(t, 0xB8, {0x10, 0x01, 0x10, 0x60}) // N H
	check_alu(t, 0xB8, {0x10, 0x20, 0x10, 0x50}) // N C
	check_alu(t, 0xB8, {0x00, 0x01, 0x00, 0x70}) // N H C
}

@(test)
sub_sets_flags :: proc(t: ^testing.T) {
	check_alu(t, 0x90, {0x46, 0x12, 0x34, 0x40}) // N
	check_alu(t, 0x90, {0x05, 0x05, 0x00, 0xC0}) // Z N
	check_alu(t, 0x90, {0x10, 0x01, 0x0F, 0x60}) // N H
	check_alu(t, 0x90, {0x10, 0x20, 0xF0, 0x50}) // N C
	check_alu(t, 0x90, {0x00, 0x01, 0xFF, 0x70}) // N H C
}

@(test)
add_clears_old_flags :: proc(t: ^testing.T) {
	// LD A,FF   LD B,1   ADD A,B (sets Z H C)   ADD A,B (sets none)
	prog := [?]u8{0x3E, 0xFF, 0x06, 0x01, 0x80, 0x80}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 4)
	testing.expect_value(t, cpu.r.a, 1)
	testing.expect_value(t, transmute(u8)cpu.r.f, 0x00)
}

@(test)
alu_reads_memory :: proc(t: ^testing.T) {
	// LD HL,C000   LD [HL],5   LD A,7   ADD A,[HL]   SUB A,[HL]   CP A,[HL]
	prog := [?]u8{0x21, 0x00, 0xC0, 0x36, 0x05, 0x3E, 0x07, 0x86, 0x96, 0xBE}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 6)
	testing.expect_value(t, cpu.r.a, 7)
	testing.expect_value(t, transmute(u8)cpu.r.f, 0x40)
	testing.expect_value(t, cyc, 12 + 12 + 8 + 3*8)
}

@(test)
loads_keep_flags :: proc(t: ^testing.T) {
	// LD A,FF   LD B,1   ADD A,B (sets Z H C)   LD C,B   LD D,9
	prog := [?]u8{0x3E, 0xFF, 0x06, 0x01, 0x80, 0x48, 0x16, 0x09}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 5)
	testing.expect_value(t, transmute(u8)cpu.r.f, 0xB0)
}