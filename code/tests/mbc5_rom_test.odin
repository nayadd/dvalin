package tests
import "core:testing"
import gb ".."

// An MBC5 ROM where every bank starts with its own number, in two bytes: low, then high.
mbc5_rom :: proc(banks: int, type: u8 = 0x1B) -> []u8 {
	rom := make([]u8, banks * 0x4000)
	for bank in 0..<banks {
		rom[bank * 0x4000] = u8(bank)
		rom[bank * 0x4000 + 1] = u8(bank >> 8)
	}
	rom[0x147] = type
	return rom
}

// The number of the bank that's at 4000 now.
current_bank :: proc(b: ^gb.Bus) -> int {
	return int(gb.bus_read(b, 0x4001)) << 8 | int(gb.bus_read(b, 0x4000))
}

@(test)
mbc5_type_test :: proc(t: ^testing.T) {
	rom := make([]u8, 0x8000); defer delete(rom)
	for type in 0x19..=0x1E {
		rom[0x147] = u8(type)
		testing.expectf(t, gb.mapper(rom) == .MBC5, "cartridge type %02X is an MBC5", type)
	}
	for type in ([]u8{0x18, 0x1F, 0x20}) {
		rom[0x147] = type
		testing.expectf(t, gb.mapper(rom) != .MBC5, "cartridge type %02X isn't an MBC5", type)
	}
}

@(test)
mbc5_all_banks_test :: proc(t: ^testing.T) {
	rom := mbc5_rom(512); defer delete(rom)                 // 8 MB, the biggest Game Boy cartridge
	b := gb.Bus{rom = rom}
	for bank in 0..<512 {
		gb.bus_write(&b, 0x2000, u8(bank))              // the low 8 bits
		gb.bus_write(&b, 0x3000, u8(bank >> 8))         // the ninth
		testing.expect_value(t, current_bank(&b), bank) // bank 0 is really bank 0
	}
}

@(test)
mbc5_two_writes_test :: proc(t: ^testing.T) {
	rom := mbc5_rom(512); defer delete(rom)
	b := gb.Bus{rom = rom}
	gb.bus_write(&b, 0x3000, 1)                             // the high bit first
	testing.expect_value(t, current_bank(&b), 0x100)
	gb.bus_write(&b, 0x2FFF, 0x34)                          // the low bits don't touch the high one
	testing.expect_value(t, current_bank(&b), 0x134)
	gb.bus_write(&b, 0x3FFF, 0)                             // and the other way around
	testing.expect_value(t, current_bank(&b), 0x34)
	gb.bus_write(&b, 0x3000, 0xFF)                          // only bit 0 counts up here
	testing.expect_value(t, current_bank(&b), 0x134)
	gb.bus_write(&b, 0x2000, 0)
	testing.expect_value(t, current_bank(&b), 0x100)
}

@(test)
older_mappers_test :: proc(t: ^testing.T) {
	for type in ([]u8{0x01, 0x13}) {                        // MBC1 and MBC3 work as before
		rom := mbc5_rom(128, type); defer delete(rom)
		b := gb.Bus{rom = rom}
		testing.expect_value(t, current_bank(&b), 1)
		gb.bus_write(&b, 0x2000, 5)
		testing.expect_value(t, current_bank(&b), 5)
		gb.bus_write(&b, 0x3000, 6)                     // here 3000 is the same as 2000
		testing.expect_value(t, current_bank(&b), 6)
		gb.bus_write(&b, 0x3000, 0)                     // and 0 still means 1
		testing.expect_value(t, current_bank(&b), 1)
	}
}