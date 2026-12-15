package tests
import "core:testing"
import gb ".."

@(test)
cb_sla_test :: proc(t: ^testing.T) {
	check_cb(t, 0x20, 0b1000_0001, 0, 0b0000_0010, 0x10) // C
	check_cb(t, 0x20, 0b1000_0000, 0, 0b0000_0000, 0x90) // Z and C
	check_cb(t, 0x20, 0b0000_0001, 1, 0b0000_0010, 0x00) // the old C is not used
}

@(test)
cb_sra_test :: proc(t: ^testing.T) {
	check_cb(t, 0x28, 0b1000_0001, 0, 0b1100_0000, 0x10) // bit 7 stays, C
	check_cb(t, 0x28, 0b0000_0010, 1, 0b0000_0001, 0x00) // the old C is not used
	check_cb(t, 0x28, 0b0000_0001, 0, 0b0000_0000, 0x90) // Z and C
}

@(test)
cb_swap_test :: proc(t: ^testing.T) {
	check_cb(t, 0x30, 0xF1, 1, 0x1F, 0x00) // C is cleared
	check_cb(t, 0x30, 0x00, 0, 0x00, 0x80) // Z
}

@(test)
cb_srl_test :: proc(t: ^testing.T) {
	check_cb(t, 0x38, 0b1000_0001, 0, 0b0100_0000, 0x10) // a 0 comes in, C
	check_cb(t, 0x38, 0b0000_0001, 0, 0b0000_0000, 0x90) // Z and C
	check_cb(t, 0x38, 0b1000_0000, 1, 0b0100_0000, 0x00) // the old C is not used
}

@(test)
halve_de_test :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x11, 0x02, 0x81, // LD DE, 8102
		0xCB, 0x3A,       // SRL D: D halves, its bottom bit goes to C
		0xCB, 0x1B,       // RR E:  E halves, with D's bit at the top
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect_value(t, gb.get_de(&cpu.r), 0x8102 / 2)
	testing.expect_value(t, cyc, 12 + 8 + 8)
}