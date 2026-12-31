package tests
import "core:os"
import "core:testing"
import gb ".."

@(test)
mbc5_ram_banks_test :: proc(t: ^testing.T) {
	rom := mbc5_rom(2); defer delete(rom)
	b := gb.Bus{rom = rom}
	gb.bus_write(&b, 0x0000, 0x0A)                          // RAM on
	for bank in 0..<16 {
		gb.bus_write(&b, 0x4000, u8(bank))
		gb.bus_write(&b, 0xA000, u8(bank + 1))
		gb.bus_write(&b, 0xBFFF, u8(bank + 101))
	}
	for bank in 0..<16 {                                    // every bank kept its own
		gb.bus_write(&b, 0x4000, u8(bank))
		testing.expect_value(t, gb.bus_read(&b, 0xA000), u8(bank + 1))
		testing.expect_value(t, gb.bus_read(&b, 0xBFFF), u8(bank + 101))
	}
	gb.bus_write(&b, 0x4000, 0x35)                          // only the low 4 bits count
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 6)
}

@(test)
older_ram_banks_test :: proc(t: ^testing.T) {
	for type in ([]u8{0x03, 0x13}) {
		rom := mbc5_rom(2, type); defer delete(rom)
		b := gb.Bus{rom = rom}
		gb.bus_write(&b, 0x0000, 0x0A)
		gb.bus_write(&b, 0x4000, 1)
		gb.bus_write(&b, 0xA000, 0x42)
		gb.bus_write(&b, 0x4000, 5)                     // 2 bits on MBC1 and MBC3: this is bank 1 again
		testing.expect_value(t, gb.bus_read(&b, 0xA000), 0x42)
	}
}

@(test)
ram_size_test :: proc(t: ^testing.T) {
	rom := make([]u8, 0x8000); defer delete(rom)
	sizes := [6]int{0x8000, 0x8000, 0x2000, 0x8000, 0x20000, 0x10000}  // codes 0 and 1 aren't used with a battery
	for size, code in sizes {
		rom[0x149] = u8(code)
		testing.expect_value(t, gb.ram_size(rom), size)
	}
	testing.expect_value(t, gb.ram_size(rom[:0x149]), 0x8000)  // too short to have the byte: don't crash
}

@(test)
more_batteries_test :: proc(t: ^testing.T) {
	rom := make([]u8, 0x8000); defer delete(rom)
	for type in ([]u8{0x0F, 0x10, 0x1E}) {                  // two MBC3s with a clock, and an MBC5 with rumble
		rom[0x147] = type
		testing.expectf(t, gb.has_battery(rom), "cartridge type %02X has a battery", type)
	}
	for type in ([]u8{0x19, 0x1A, 0x1C, 0x1D}) {
		rom[0x147] = type
		testing.expectf(t, !gb.has_battery(rom), "cartridge type %02X has no battery", type)
	}
}

@(test)
save_size_test :: proc(t: ^testing.T) {
	path := "save_size_test.sav"
	defer os.remove(path)
	rom := mbc5_rom(2); defer delete(rom)
	b := new(gb.Bus); defer free(b)
	b.rom = rom
	for i in 0..<len(b.eram) do b.eram[i] = u8(i >> 13) + 1  // each bank is full of its number + 1
	for code in ([]u8{0x02, 0x04}) {
		rom[0x149] = code
		gb.write_save(b, path)
		data, err := os.read_entire_file(path, context.allocator)
		testing.expect(t, err == nil)
		testing.expect_value(t, len(data), code == 0x02 ? 0x2000 : 0x20000)  // 1 bank, then 16
		testing.expect_value(t, data[len(data) - 1], code == 0x02 ? 1 : 16)
		delete(data)
	}
	second := new(gb.Bus); defer free(second)               // all 16 banks come back
	gb.load_save(second, path)
	testing.expect_value(t, second.eram[0x1FFFF], 16)
}