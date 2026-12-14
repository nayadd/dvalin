package tests
import "core:testing"
import gb ".."

@(test)
r8_index_order :: proc(t: ^testing.T) {
	b: gb.Bus
	cpu := gb.Cpu{bus = &b}
	cpu.r.b = 1; cpu.r.c = 2; cpu.r.d = 3; cpu.r.e = 4
	cpu.r.h = 0xC0; cpu.r.l = 0x10; cpu.r.a = 7
	gb.bus_write(&b, 0xC010, 0x99)
	expected := [8]u8{1, 2, 3, 4, 0xC0, 0x10, 0x99, 7}
	for want, i in expected {
		testing.expect_value(t, gb.get_r8(&cpu, u8(i)), want)
	}
}

@(test)
ld_every_r8_n8 :: proc(t: ^testing.T) {
	// B=1 C=2 D=3 E=4 H=C0 L=10 A=7, then [HL]=99
	prog := [?]u8{0x06, 1, 0x0E, 2, 0x16, 3, 0x1E, 4, 0x26, 0xC0, 0x2E, 0x10, 0x3E, 7, 0x36, 0x99}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 8)
	testing.expect_value(t, gb.get_bc(&cpu.r), 0x0102)
	testing.expect_value(t, gb.get_de(&cpu.r), 0x0304)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0xC010)
	testing.expect_value(t, cpu.r.a, 7)
	testing.expect_value(t, gb.bus_read(&b, 0xC010), 0x99)
	testing.expect_value(t, cyc, 7*8 + 12)
}

@(test)
ld_register_to_register :: proc(t: ^testing.T) {
	// LD A,42   LD B,A   LD E,B
	prog := [?]u8{0x3E, 0x42, 0x47, 0x58}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.b, 0x42)
	testing.expect_value(t, cpu.r.e, 0x42)
	testing.expect_value(t, cyc, 8 + 4 + 4)
}

@(test)
ld_through_memory :: proc(t: ^testing.T) {
	// LD HL,C123   LD A,55   LD [HL],A   LD D,[HL]
	prog := [?]u8{0x21, 0x23, 0xC1, 0x3E, 0x55, 0x77, 0x56}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 4)
	testing.expect_value(t, gb.bus_read(&b, 0xC123), 0x55)
	testing.expect_value(t, cpu.r.d, 0x55)
	testing.expect_value(t, cyc, 12 + 8 + 8 + 8)
}

@(test)
halt_is_not_a_load :: proc(t: ^testing.T) {
	prog := [?]u8{0x76}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 1)
	testing.expect(t, cpu.halted)
	testing.expect_value(t, cyc, 4)
}

@(test)
whole_block_is_covered :: proc(t: ^testing.T) {
	// Every opcode from 40 to 7F except HALT, back to back.
	prog: [63]u8
	n := 0
	for op in 0x40..=0x7F {
		if op == 0x76 do continue
		prog[n] = u8(op)
		n += 1
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 63)
	testing.expect_value(t, cpu.r.pc, 63)
	testing.expect(t, !cpu.halted)
	testing.expect_value(t, cyc, 49*4 + 14*8)
}