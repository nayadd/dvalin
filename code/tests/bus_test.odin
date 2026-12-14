package tests
import "core:testing"
import gb ".."

@(test)
rom_is_read_only :: proc(t: ^testing.T) {
	rom := make([]u8, 0x8000); defer delete(rom)
	rom[0x0150] = 0xAB
	b := gb.Bus{rom = rom}
	testing.expect_value(t, gb.bus_read(&b, 0x0150), 0xAB)
	gb.bus_write(&b, 0x0150, 0x00)
	testing.expect_value(t, gb.bus_read(&b, 0x0150), 0xAB)
}

@(test)
echo_mirrors_wram :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xC005, 0x42)
	testing.expect_value(t, gb.bus_read(&b, 0xE005), 0x42)
	gb.bus_write(&b, 0xE006, 0x07)
	testing.expect_value(t, gb.bus_read(&b, 0xC006), 0x07)
}

@(test)
little_endian :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write16(&b, 0xFF80, 0xBEEF)
	testing.expect_value(t, gb.bus_read(&b, 0xFF80), 0xEF)
	testing.expect_value(t, gb.bus_read(&b, 0xFF81), 0xBE)
	testing.expect_value(t, gb.bus_read16(&b, 0xFF80), 0xBEEF)
}

@(test)
regions_round_trip :: proc(t: ^testing.T) {
	b: gb.Bus
	addrs := [?]u16{0x8000, 0x9FFF, 0xA123, 0xDFFF, 0xFE00, 0xFF44, 0xFFFE, 0xFFFF}
	for a, i in addrs {
		gb.bus_write(&b, a, u8(i + 1))
		testing.expect_value(t, gb.bus_read(&b, a), u8(i + 1))
	}
}

@(test)
unusable_reads_ff :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFEA0, 0x12)
	testing.expect_value(t, gb.bus_read(&b, 0xFEA0), 0xFF)
}