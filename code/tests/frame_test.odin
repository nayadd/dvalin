package tests
import "core:testing"
import gb ".."

@(test)
frame_length_test :: proc(t: ^testing.T) {
	prog := [?]u8{0x18, 0xFE}              // JR -2: loops forever, 12 cycles each time
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cycles := gb.run_frame(&cpu)
	testing.expect_value(t, cycles, 70224) // 5852 loops exactly
	testing.expect_value(t, b.io[0x04], 18) // the timer ran too: 70224 / 256 = 274, and 274 - 256 = 18
}