package tests
import "core:testing"
import gb ".."

DMA  :: 0x46
BGP  :: 0x47
OBP0 :: 0x48
OBP1 :: 0x49

@(test)
palette_shade_test :: proc(t: ^testing.T) {
	for color in u8(0)..<4 {
		testing.expect_value(t, gb.palette_shade(0xE4, color), color)      // 11 10 01 00: no change
		testing.expect_value(t, gb.palette_shade(0x1B, color), 3 - color)  // 00 01 10 11: reversed
		testing.expect_value(t, gb.palette_shade(0x00, color), 0)          // everything is the lightest
	}
	testing.expect_value(t, gb.palette_shade(0xD2, 0), 2)  // 11 01 00 10
	testing.expect_value(t, gb.palette_shade(0xD2, 1), 0)
	testing.expect_value(t, gb.palette_shade(0xD2, 2), 1)
	testing.expect_value(t, gb.palette_shade(0xD2, 3), 3)
}

@(test)
background_palette_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	b.io[BGP] = 0x1B                                         // reversed
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 0)    // colour 3 is now shade 0
	testing.expect_value(t, gb.screen_pixel(&b, 2, 1), 3)    // colour 0 is now shade 3
	b.io[LCDC] = 0x91                                        // the same with sprites off
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 0)
	testing.expect_value(t, gb.screen_pixel(&b, 2, 1), 3)
}

@(test)
sprite_palette_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	b.io[OBP0] = 0x08                                        // colour 1 is shade 2
	b.io[OBP1] = 0x0C                                        // colour 1 is shade 3
	put_sprite(&b, 0, 0, 0, 1)                               // tile 1 is all colour 1
	put_sprite(&b, 1, 8, 0, 1, 0x10)                         // flag bit 4: use OBP1
	testing.expect_value(t, gb.screen_pixel(&b, 2, 1), 2)
	testing.expect_value(t, gb.screen_pixel(&b, 8 + 2, 1), 3)
}

// The see-through and "behind" rules use colour numbers, from before the palettes.
@(test)
palette_last_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	b.io[OBP0] = 0x00                                        // every sprite colour is shade 0...
	put_sprite(&b, 0, 0, 0, 1)
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 0)    // ...but colour 1 is still solid
	b.io[OBP0] = 0xE4
	b.io[BGP] = 0x1B                                         // colour 3 shows as 0, colour 0 as 3
	put_sprite(&b, 0, 0, 0, 1, 0x80)                         // behind the background
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 0)    // background colour 3: it covers the sprite
	testing.expect_value(t, gb.screen_pixel(&b, 2, 1), 1)    // background colour 0: the sprite shows
}

@(test)
dma_test :: proc(t: ^testing.T) {
	b: gb.Bus
	for i in 0..<256 do gb.bus_write(&b, 0xC100 + u16(i), u8(i) + 1)
	gb.bus_write(&b, 0xFF46, 0xC1)                           // copy from C100
	for i in 0..<160 {
		if b.oam[i] != u8(i) + 1 {
			testing.expectf(t, false, "oam[%d]: expected %d, got %d", i, u8(i) + 1, b.oam[i])
			return
		}
	}
	testing.expect_value(t, b.hram[0], 0)                    // nothing else has changed
	testing.expect_value(t, gb.bus_read(&b, 0xFF46), 0xC1)   // reads back the last value written
}

@(test)
dma_from_rom_test :: proc(t: ^testing.T) {
	rom: [0x200]u8
	for i in 0..<160 do rom[0x100 + i] = u8(200 - i)
	b := gb.Bus{rom = rom[:]}
	gb.bus_write(&b, 0xFF46, 0x01)                           // copy from 0100
	testing.expect_value(t, b.oam[0], 200)
	testing.expect_value(t, b.oam[159], 41)
}