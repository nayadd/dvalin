package tests
import "core:testing"
import gb ".."

@(test)
push_writes_memory :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0x00, 0xE0, // LD SP, E000
		0x01, 0x34, 0x12, // LD BC, 1234
		0xC5,             // PUSH BC
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.sp, 0xDFFE)
	testing.expect_value(t, gb.bus_read(&b, 0xDFFF), 0x12)
	testing.expect_value(t, gb.bus_read(&b, 0xDFFE), 0x34)
	testing.expect_value(t, gb.get_bc(&cpu.r), 0x1234)
	testing.expect_value(t, cyc, 12 + 12 + 16)
}

@(test)
push_pop_swaps :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0x00, 0xE0, // LD SP, E000
		0x01, 0x11, 0x11, // LD BC, 1111
		0x11, 0x22, 0x22, // LD DE, 2222
		0xC5,             // PUSH BC
		0xD5,             // PUSH DE
		0xC1,             // POP BC
		0xD1,             // POP DE
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 7)
	testing.expect_value(t, gb.get_bc(&cpu.r), 0x2222)
	testing.expect_value(t, gb.get_de(&cpu.r), 0x1111)
	testing.expect_value(t, cpu.r.sp, 0xE000)
	testing.expect_value(t, cyc, 3*12 + 2*16 + 2*12)
}

@(test)
push_pop_hl_and_af :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0x00, 0xE0, // LD SP, E000
		0x21, 0xFF, 0x12, // LD HL, 12FF
		0xE5,             // PUSH HL
		0xF1,             // POP AF: the low 4 bits of F stay 0
		0xF5,             // PUSH AF
		0xE1,             // POP HL
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 6)
	testing.expect_value(t, gb.get_af(&cpu.r), 0x12F0)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0x12F0)
	testing.expect_value(t, cpu.r.sp, 0xE000)
	testing.expect_value(t, cyc, 2*12 + 2*16 + 2*12)
}

CALL_PROGRAM :: [?]u8{
	0x31, 0x00, 0xE0, // 0000: LD SP, E000
	0xCD, 0x08, 0x00, // 0003: CALL 0008
	0x3C,             // 0006: INC A
	0x76,             // 0007: HALT
	0x3E, 0x41,       // 0008: LD A, 41   (the function)
	0xC9,             // 000A: RET
}

@(test)
call_saves_return_address :: proc(t: ^testing.T) {
	prog := CALL_PROGRAM
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 2)
	testing.expect_value(t, cpu.r.pc, 0x0008)
	testing.expect_value(t, cpu.r.sp, 0xDFFE)
	testing.expect_value(t, gb.bus_read16(&b, 0xDFFE), 0x0006)
	testing.expect_value(t, cyc, 12 + 24)
}

@(test)
call_and_return :: proc(t: ^testing.T) {
	prog := CALL_PROGRAM
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 5)
	testing.expect_value(t, cpu.r.a, 0x42)
	testing.expect_value(t, cpu.r.pc, 0x0007)
	testing.expect_value(t, cpu.r.sp, 0xE000)
	testing.expect_value(t, cyc, 12 + 24 + 8 + 16 + 4)
}

@(test)
nested_calls :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0x00, 0xE0, // 0000: LD SP, E000
		0xCD, 0x07, 0x00, // 0003: CALL draw
		0x76,             // 0006: HALT
		0x04,             // 0007: draw:  INC B
		0xCD, 0x0D, 0x00, // 0008:        CALL clear
		0x04,             // 000B:        INC B
		0xC9,             // 000C:        RET
		0x0E, 0x05,       // 000D: clear: LD C, 5
		0xC9,             // 000F:        RET
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 8)
	testing.expect_value(t, cpu.r.b, 2)
	testing.expect_value(t, cpu.r.c, 5)
	testing.expect_value(t, cpu.r.pc, 0x0006)
	testing.expect_value(t, cpu.r.sp, 0xE000)
}