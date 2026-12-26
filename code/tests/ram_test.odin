package tests
import "core:testing"
import gb ".."

@(test)
ram_enable_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xA000, 0x11)                          // off at power-on: the write is lost
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0xFF)  // and reads give FF
	gb.bus_write(&b, 0x0000, 0x0A)                          // switch it on
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0x00)
	gb.bus_write(&b, 0xA000, 0x42)
	gb.bus_write(&b, 0xBFFF, 0x43)
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0x42)
	testing.expect_value(t, gb.bus_read(&b, 0xBFFF), 0x43)
	gb.bus_write(&b, 0x0000, 0x00)                          // switch it off
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0xFF)
	gb.bus_write(&b, 0x0000, 0x0A)                          // on again: nothing was lost
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0x42)
}

@(test)
ram_enable_nibble_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0x1FFF, 0x3A)                          // any address up to 1FFF, and only the low nibble counts
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0x00)
	gb.bus_write(&b, 0x0000, 0x0B)                          // anything but A switches it off
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0xFF)
	gb.bus_write(&b, 0x0000, 0x0A)
	gb.bus_write(&b, 0x0000, 0xA0)                          // the low nibble is 0: off
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0xFF)
}

@(test)
ram_bank_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0x0000, 0x0A)
	for bank in 0..<4 {
		gb.bus_write(&b, 0x4000, u8(bank))
		gb.bus_write(&b, 0xA000, u8(0x10 + bank))
		gb.bus_write(&b, 0xB000, u8(0x20 + bank))
	}
	for bank in 0..<4 {
		gb.bus_write(&b, 0x5FFF, u8(bank))                  // any address from 4000 to 5FFF
		testing.expect_value(t, gb.bus_read(&b, 0xA000), u8(0x10 + bank))
		testing.expect_value(t, gb.bus_read(&b, 0xB000), u8(0x20 + bank))
	}
	gb.bus_write(&b, 0x4000, 0xFE)                          // only 2 bits: bank 2
	testing.expect_value(t, gb.bus_read(&b, 0xA000), 0x12)
}