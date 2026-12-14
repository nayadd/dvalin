package tests
import "core:testing"
import gb ".."

@(test)
pairs :: proc(t: ^testing.T) {
	r: gb.Registers
	gb.set_bc(&r, 0x1234)
	testing.expect_value(t, r.b, 0x12)
	testing.expect_value(t, r.c, 0x34)
	gb.set_hl(&r, 0xBEEF)
	testing.expect_value(t, gb.get_hl(&r), 0xBEEF)
}

@(test)
af_masks_low_nibble :: proc(t: ^testing.T) {
	r: gb.Registers
	gb.set_af(&r, 0xFFFF)
	testing.expect_value(t, gb.get_af(&r), 0xFFF0)
}

@(test)
flags :: proc(t: ^testing.T) {
	r: gb.Registers
	r.f.c = true
    testing.expect_value(t, transmute(u8)r.f, 0x10)
    r.f.z = true
    testing.expect_value(t, transmute(u8)r.f, 0x90)
    r.f.c = false
    testing.expect(t, r.f.z && !r.f.c)
}