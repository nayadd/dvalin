
package tests
import "core:testing"
import gb ".."

WY :: 0x4A
WX :: 0x4B

// Background: map 9800, light gray everywhere (colour 1).
// Window: map 9C00, black everywhere (colour 3), except its top-left tile, which is colour 2.
window_scene :: proc(b: ^gb.Bus, wx, wy: u8) {
	for row in 0..<8 {
		b.vram[1 * 16 + row * 2] = 0xFF                              // tile 1: colour 1
		b.vram[2 * 16 + row * 2 + 1] = 0xFF                          // tile 2: colour 2
		b.vram[3 * 16 + row * 2] = 0xFF                              // tile 3: colour 3
		b.vram[3 * 16 + row * 2 + 1] = 0xFF
	}
	for i in 0..<0x400 {
		b.vram[0x1800 + i] = 1
		b.vram[0x1C00 + i] = 3
	}
	b.vram[0x1C00] = 2
	b.io[LCDC] = 0xF1                                                // screen, window (map 9C00), tiles at 8000, background
	b.io[BGP] = 0xE4
	b.io[WX], b.io[WY] = wx, wy
}

@(test)
window_position_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 87, 100)                                        // from x = 80 (WX - 7), y = 100
	testing.expect_value(t, gb.screen_pixel(&b, 0, 0), 1)            // the background
	testing.expect_value(t, gb.screen_pixel(&b, 79, 120), 1)         // just left of the window
	testing.expect_value(t, gb.screen_pixel(&b, 120, 99), 1)         // just above it
	testing.expect_value(t, gb.screen_pixel(&b, 120, 100), 3)        // its first line
	testing.expect_value(t, gb.screen_pixel(&b, 80, 120), 3)         // its first column
	testing.expect_value(t, gb.screen_pixel(&b, 159, 143), 3)        // and on to the corner of the screen
}

@(test)
window_off_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 87, 100)
	b.io[LCDC] = 0xD1                                                // bit 5 off
	testing.expect_value(t, gb.screen_pixel(&b, 120, 120), 1)
}

@(test)
window_no_scroll_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 87, 100)
	b.io[SCX], b.io[SCY] = 50, 30                                    // the window ignores these
	testing.expect_value(t, gb.screen_pixel(&b, 80, 100), 2)         // it always starts at the top left of its map
	testing.expect_value(t, gb.screen_pixel(&b, 87, 107), 2)         // the other corner of that tile
	testing.expect_value(t, gb.screen_pixel(&b, 88, 107), 3)
	testing.expect_value(t, gb.screen_pixel(&b, 87, 108), 3)
}

@(test)
window_map_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 87, 100)
	b.io[LCDC] = 0xB9                                                // bit 6 off, bit 3 on: the maps swap
	testing.expect_value(t, gb.screen_pixel(&b, 120, 120), 1)        // the window reads 9800
	testing.expect_value(t, gb.screen_pixel(&b, 20, 20), 3)          // the background reads 9C00
}

@(test)
window_left_edge_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 7, 0)                                           // WX = 7: the whole screen
	testing.expect_value(t, gb.screen_pixel(&b, 0, 0), 2)
	testing.expect_value(t, gb.screen_pixel(&b, 8, 0), 3)
	b.io[WX] = 4                                                     // 3 pixels are off the left edge
	testing.expect_value(t, gb.screen_pixel(&b, 4, 0), 2)
	testing.expect_value(t, gb.screen_pixel(&b, 5, 0), 3)
	b.io[WX] = 167                                                   // too far right to see
	testing.expect_value(t, gb.screen_pixel(&b, 159, 0), 1)
}

@(test)
window_tiles_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 7, 0)
	b.io[LCDC] = 0xE1                                                // bit 4 off: tiles 0 to 127 are at 9000
	for i in 0..<16 do b.vram[0x1000 + 3 * 16 + i] = i % 2 == 0 ? 0xFF : 0   // tile 3 there: colour 1
	testing.expect_value(t, gb.screen_pixel(&b, 100, 100), 1)
}

// "Behind the background" means behind the window too.
@(test)
window_sprite_test :: proc(t: ^testing.T) {
	b: gb.Bus
	window_scene(&b, 7, 0)
	b.io[LCDC] |= 0x02
	b.io[OBP0] = 0xE4
	b.oam[0], b.oam[1], b.oam[2] = 66, 58, 1                         // at (50, 50), colour 1
	testing.expect_value(t, gb.screen_pixel(&b, 50, 50), 1)          // in front of the window
	b.oam[3] = 0x80
	testing.expect_value(t, gb.screen_pixel(&b, 50, 50), 3)          // behind it
}