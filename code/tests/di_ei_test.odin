package tests
import "core:testing"
import gb ".."

@(test)
di_ei_test :: proc(t: ^testing.T) {
	prog := [?]u8{0xFB, 0xF3} // EI, DI
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cyc := gb.step(&cpu)
	testing.expect(t, cpu.ime)
	testing.expect_value(t, cyc, 4)
	cyc = gb.step(&cpu)
	testing.expect(t, !cpu.ime)
	testing.expect_value(t, cyc, 4)
}