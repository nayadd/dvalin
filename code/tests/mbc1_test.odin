package tests
import "core:testing"
import gb ".."

// A cartridge where every byte holds its own bank number: bank 0 is all 0s, bank 1 all 1s...
banked_rom :: proc(banks: int) -> []u8 {
	rom := make([]u8, banks * 0x4000)
	for i in 0..<len(rom) do rom[i] = u8(i / 0x4000)
	return rom
}

@(test)
mbc1_start_test :: proc(t: ^testing.T) {
	rom := banked_rom(4); defer delete(rom)
	b := gb.Bus{rom = rom}
	testing.expect_value(t, gb.bus_read(&b, 0x0000), 0)      // the fixed half
	testing.expect_value(t, gb.bus_read(&b, 0x3FFF), 0)
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 1)      // the window starts on bank 1
	testing.expect_value(t, gb.bus_read(&b, 0x7FFF), 1)
}

@(test)
mbc1_switch_test :: proc(t: ^testing.T) {
	rom := banked_rom(32); defer delete(rom)
	b := gb.Bus{rom = rom}
	for bank in 1..<32 {
		gb.bus_write(&b, 0x2000, u8(bank))
		testing.expect_value(t, gb.bus_read(&b, 0x4000), u8(bank))   // first byte of the window
		testing.expect_value(t, gb.bus_read(&b, 0x7FFF), u8(bank))   // and the last
		testing.expect_value(t, gb.bus_read(&b, 0x3FFF), 0)          // bank 0 never moves
	}
}

@(test)
mbc1_bank_zero_test :: proc(t: ^testing.T) {
	rom := banked_rom(4); defer delete(rom)
	b := gb.Bus{rom = rom}
	gb.bus_write(&b, 0x2000, 3)
	gb.bus_write(&b, 0x2000, 0)                              // asking for bank 0 gives bank 1
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 1)
}

@(test)
mbc1_five_bits_test :: proc(t: ^testing.T) {
	rom := banked_rom(4); defer delete(rom)
	b := gb.Bus{rom = rom}
	gb.bus_write(&b, 0x2000, 0xE2)                           // 111 00010: only the low 5 bits count
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 2)
	gb.bus_write(&b, 0x2000, 0x20)                           // 001 00000: the low 5 bits are 0
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 1)
}

@(test)
mbc1_range_test :: proc(t: ^testing.T) {
	rom := banked_rom(4); defer delete(rom)
	b := gb.Bus{rom = rom}
	gb.bus_write(&b, 0x3FFF, 2)                              // any address from 2000 to 3FFF works
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 2)
	gb.bus_write(&b, 0x1FFF, 3)                              // these two aren't the bank register
	gb.bus_write(&b, 0x4000, 3)
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 2)
	testing.expect_value(t, rom[0x3FFF], 0)                  // and the ROM itself never changes
	testing.expect_value(t, rom[0x4000], 1)
}

// A tiny game: switch to bank 2, then call a function that lives there.
@(test)
mbc1_game_test :: proc(t: ^testing.T) {
	rom := make([]u8, 4 * 0x4000); defer delete(rom)
	main_code := [?]u8{
		0x3E, 0x02,        // LD A, 2
		0xEA, 0x00, 0x20,  // LD [2000], A   put bank 2 in the window
		0xCD, 0x00, 0x40,  // CALL 4000
	}
	copy(rom[:], main_code[:])
	for bank in 1..<4 {                                      // the same function in banks 1 to 3...
		at := bank * 0x4000
		rom[at], rom[at + 1], rom[at + 2] = 0x06, u8(bank * 0x11), 0xC9   // LD B, 11/22/33 · RET
	}
	b := gb.Bus{rom = rom}
	cpu := gb.Cpu{bus = &b}
	cpu.r.sp = 0xFFFE
	for _ in 0..<5 do gb.step(&cpu)
	testing.expect_value(t, cpu.r.b, 0x22)                   // ...and we want the one in bank 2
	testing.expect_value(t, cpu.r.pc, 0x0008)                // back home, in bank 0
}