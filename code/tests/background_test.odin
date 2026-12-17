package tests
import "core:testing"
import gb ".."

LCDC :: 0x40
SCY  :: 0x42
SCX  :: 0x43

@(test)
bg_map_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x91                      // map at 9800, tiles from 8000
	put_tile(&b, 0x8050)                   // the example tile is tile 5
	gb.bus_write(&b, 0x9822, 5)            // map row 1, column 2 says "tile 5"
	testing.expect_value(t, gb.bg_pixel(&b, 16 + 1, 8 + 0), 2)  // pixel (1, 0) of the tile
	testing.expect_value(t, gb.bg_pixel(&b, 16 + 3, 8 + 7), 3)  // pixel (3, 7)
	testing.expect_value(t, gb.bg_pixel(&b, 1, 0), 0)           // row 0, column 0: tile 0, empty
}

@(test)
bg_second_map_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x99                      // bit 3 on: map at 9C00
	put_tile(&b, 0x8050)
	gb.bus_write(&b, 0x9C00, 5)
	testing.expect_value(t, gb.bg_pixel(&b, 1, 0), 2)
}

@(test)
bg_scroll_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x91
	put_tile(&b, 0x8050)
	gb.bus_write(&b, 0x9822, 5)
	b.io[SCX] = 16
	b.io[SCY] = 8
	testing.expect_value(t, gb.bg_pixel(&b, 1, 0), 2)  // the view moved: tile 5 is at the top left
}

@(test)
bg_wraps_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x91
	put_tile(&b, 0x8050)
	gb.bus_write(&b, 0x981F, 5)            // row 0, column 31: the right edge of the map
	gb.bus_write(&b, 0x9800, 5)            // row 0, column 0: the left edge
	b.io[SCX] = 248                        // the view starts 8 pixels before the right edge
	testing.expect_value(t, gb.bg_pixel(&b, 1, 0), 2)      // 248 + 1: column 31
	testing.expect_value(t, gb.bg_pixel(&b, 8 + 1, 0), 2)  // 248 + 9 = 257: wraps to column 0
}

@(test)
bg_signed_tiles_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x81                      // bit 4 off: the 8800 method
	put_tile(&b, 0x9050)                   // tile 5 now lives at 9000 + 5 * 16
	put_tile(&b, 0x8800)                   // and tile 128 at 8800
	gb.bus_write(&b, 0x9800, 5)
	gb.bus_write(&b, 0x9801, 128)
	testing.expect_value(t, gb.bg_pixel(&b, 1, 0), 2)
	testing.expect_value(t, gb.bg_pixel(&b, 8 + 1, 0), 2)
}