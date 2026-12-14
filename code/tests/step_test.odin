package tests
import "core:testing"
import gb ".."

run :: proc(b: ^gb.Bus, program: []u8, steps: int) -> (cpu: gb.Cpu, cycles: int) {
	b.rom = program
	cpu.bus = b
	for _ in 0..<steps do cycles += gb.step(&cpu)
	return
}

@(test)
nop :: proc(t: ^testing.T) {
	prog := [?]u8{0x00}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 1)
	testing.expect_value(t, cpu.r.pc, 1)
	testing.expect_value(t, cyc, 4)
}

@(test)
ld_r8_n8 :: proc(t: ^testing.T) {
	prog := [?]u8{0x06, 0x42, 0x3E, 0x07}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 2)
	testing.expect_value(t, cpu.r.b, 0x42)
	testing.expect_value(t, cpu.r.a, 0x07)
	testing.expect_value(t, cpu.r.pc, 4)
	testing.expect_value(t, cyc, 16)
}

@(test)
ld_r16_n16 :: proc(t: ^testing.T) {
	prog := [?]u8{0x21, 0xEF, 0xBE, 0x31, 0xFE, 0xFF}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 2)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0xBEEF)
	testing.expect_value(t, cpu.r.sp, 0xFFFE)
	testing.expect_value(t, cyc, 24)
}

@(test)
jp_loops :: proc(t: ^testing.T) {
	// 0000: LD A,1   0002: JP 0000
	prog := [?]u8{0x3E, 0x01, 0xC3, 0x00, 0x00}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.pc, 0x0002)
	testing.expect_value(t, cyc, 8 + 16 + 8)
}