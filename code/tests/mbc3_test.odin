package tests
import "core:testing"
import gb ".."

@(test)
mapper_test :: proc(t: ^testing.T) {
	rom := make([]u8, 0x8000); defer delete(rom)
	for type in ([]u8{0x0F, 0x10, 0x11, 0x12, 0x13}) {
		rom[0x147] = type
		testing.expectf(t, gb.mapper(rom) == .MBC3, "cartridge type %02X is an MBC3", type)
	}
	for type in ([]u8{0x00, 0x01, 0x02, 0x03}) {            // the rest works as it did before
		rom[0x147] = type
		testing.expectf(t, gb.mapper(rom) == .MBC1, "cartridge type %02X should give .MBC1", type)
	}
	testing.expect_value(t, gb.mapper(rom[:0x147]), gb.Mapper.MBC1)  // too short to have the byte: don't crash
}

@(test)
rom_bank_mask_test :: proc(t: ^testing.T) {
	testing.expect_value(t, gb.rom_bank_mask(.MBC1), 0x1F)
	testing.expect_value(t, gb.rom_bank_mask(.MBC3), 0x7F)
}

@(test)
mbc3_switch_test :: proc(t: ^testing.T) {
	rom := banked_rom(128); defer delete(rom)               // 2 MB, the biggest MBC3 cartridge
	rom[0x147] = 0x13                                       // the type in Pokémon Red
	b := gb.Bus{rom = rom}
	for bank in 1..<128 {
		gb.bus_write(&b, 0x2000, u8(bank))
		testing.expect_value(t, gb.bus_read(&b, 0x4000), u8(bank))
		testing.expect_value(t, gb.bus_read(&b, 0x7FFF), u8(bank))
	}
	gb.bus_write(&b, 0x2000, 0)                             // 0 still means 1
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 1)
	gb.bus_write(&b, 0x2000, 0xA2)                          // 1 0100010: only the low 7 bits count
	testing.expect_value(t, gb.bus_read(&b, 0x4000), 0x22)
}