package tests
import "core:os"
import "core:testing"
import gb ".."

@(test)
has_battery_test :: proc(t: ^testing.T) {
	rom := make([]u8, 0x8000); defer delete(rom)
	for type in ([]u8{0x03, 0x13, 0x1B}) {                  // MBC1, MBC3 and MBC5, each with RAM and a battery
		rom[0x147] = type
		testing.expectf(t, gb.has_battery(rom), "cartridge type %02X has a battery", type)
	}
	for type in ([]u8{0x00, 0x01, 0x02, 0x11, 0x12}) {
		rom[0x147] = type
		testing.expectf(t, !gb.has_battery(rom), "cartridge type %02X has no battery", type)
	}
}

@(test)
save_path_test :: proc(t: ^testing.T) {
	path := gb.save_path("roms/My Game.gb")
	defer delete(path)
	testing.expect_value(t, path, "roms/My Game.sav")
}

@(test)
save_file_test :: proc(t: ^testing.T) {
	path := "save_file_test.sav"
	os.remove(path)
	defer os.remove(path)

	first: gb.Bus
	gb.load_save(&first, path)                              // no file yet: that's fine, it's the first time
	testing.expect_value(t, first.eram[0], 0)
	first.eram[0x0000] = 0x42
	first.eram[0x7FFF] = 0x43                               // the last byte of bank 3
	gb.write_save(&first, path)

	second: gb.Bus                                          // the emulator starts again
	gb.load_save(&second, path)
	testing.expect_value(t, second.eram[0x0000], 0x42)
	testing.expect_value(t, second.eram[0x7FFF], 0x43)
}