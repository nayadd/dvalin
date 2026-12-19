package tests
import "core:testing"
import gb ".."

// Puts a sprite in OAM: byte 0 is Y + 16, byte 1 is X + 8, then the tile and the flags.
put_sprite :: proc(b: ^gb.Bus, i: int, x, y: int, tile: u8, flags: u8 = 0) {
	b.oam[i*4 + 0] = u8(y + 16)
	b.oam[i*4 + 1] = u8(x + 8)
	b.oam[i*4 + 2] = tile
	b.oam[i*4 + 3] = flags
}

@(test)
sprite_position_test :: proc(t: ^testing.T) {
	b: gb.Bus
	put_tile(&b, 0x8050)                    // the example tile is tile 5
	put_tile(&b, 0x8060)                    // its neighbour, to catch reading one row too many
	put_sprite(&b, 1, 20, 30, 5)            // sprite 1, at (20, 30)
	want := EXAMPLE_PIXELS
	for y in 0..<8 {
		for x in 0..<8 {
			got := gb.sprite_pixel(&b, 1, u8(20 + x), u8(30 + y))
			testing.expectf(t, got == want[y][x], "pixel x=%d y=%d: expected %d, got %d", x, y, want[y][x], got)
		}
	}
	for y in 0..<gb.SCREEN_H {              // everywhere else, there's no sprite
		for x in 0..<gb.SCREEN_W {
			if x >= 20 && x < 28 && y >= 30 && y < 38 do continue
			got := gb.sprite_pixel(&b, 1, u8(x), u8(y))
			if got != 0 {
				testing.expectf(t, false, "screen pixel (%d, %d) is outside the sprite: expected 0, got %d", x, y, got)
				return
			}
		}
	}
}

@(test)
sprite_edge_test :: proc(t: ^testing.T) {
	b: gb.Bus
	put_tile(&b, 0x8050)
	put_sprite(&b, 0, -3, -4, 5)            // partly off the top left corner
	testing.expect_value(t, gb.sprite_pixel(&b, 0, 0, 0), 3)  // pixel (3, 4) of the tile
	testing.expect_value(t, gb.sprite_pixel(&b, 0, 2, 3), 2)  // pixel (5, 7)
}

@(test)
sprite_flip_test :: proc(t: ^testing.T) {
	b: gb.Bus
	put_tile(&b, 0x8050)
	want := EXAMPLE_PIXELS
	put_sprite(&b, 0, 0, 0, 5, 0x20)        // X flip
	put_sprite(&b, 1, 0, 0, 5, 0x40)        // Y flip
	put_sprite(&b, 2, 0, 0, 5, 0x60)        // both
	for y in 0..<8 {
		for x in 0..<8 {
			fx := gb.sprite_pixel(&b, 0, u8(x), u8(y))
			fy := gb.sprite_pixel(&b, 1, u8(x), u8(y))
			both := gb.sprite_pixel(&b, 2, u8(x), u8(y))
			testing.expectf(t, fx == want[y][7-x], "X flip, x=%d y=%d: expected %d, got %d", x, y, want[y][7-x], fx)
			testing.expectf(t, fy == want[7-y][x], "Y flip, x=%d y=%d: expected %d, got %d", x, y, want[7-y][x], fy)
			testing.expectf(t, both == want[7-y][7-x], "both flips, x=%d y=%d: expected %d, got %d", x, y, want[7-y][7-x], both)
		}
	}
}

// Background: the example tile everywhere. Its pixel (1, 1) is shade 3, and (2, 1) is shade 0.
sprite_scene :: proc(b: ^gb.Bus) {
	b.io[LCDC] = 0x93                       // like 0x91, plus bit 1: sprites on
    b.io[BGP], b.io[OBP0], b.io[OBP1] = 0xE4, 0xE4, 0xE4
	put_tile(b, 0x8000)                     // tile 0 fills the map
	for i in 0..<16 do b.vram[16 + i] = i % 2 == 0 ? 0xFF : 0x00  // tile 1: all shade 1
	for i in 0..<16 do b.vram[32 + i] = i % 2 == 0 ? 0x00 : 0xFF  // tile 2: all shade 2
}

@(test)
sprite_over_background_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 3)      // no sprites yet: the background
	put_sprite(&b, 39, 0, 0, 1)                                // the last of the 40 sprites
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 1)      // the sprite covers the background
	testing.expect_value(t, gb.screen_pixel(&b, 9, 1), 3)      // next to the sprite: the background
	b.io[LCDC] = 0x91                                          // sprites off
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 3)
}

@(test)
sprite_transparent_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	put_sprite(&b, 0, 1, 0, 0)                                 // the example tile, 1 pixel to the right
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 3)      // sprite pixel 0 is see-through
	put_sprite(&b, 1, 0, 0, 2)                                 // a second sprite underneath
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 2)      // seen through the first one
	testing.expect_value(t, gb.screen_pixel(&b, 2, 1), 3)      // where both are solid, sprite 0 wins
}

@(test)
sprite_behind_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	put_sprite(&b, 0, 0, 0, 1, 0x80)                           // flag bit 7: behind the background
	testing.expect_value(t, gb.screen_pixel(&b, 1, 1), 3)      // the background's 3 covers it
	testing.expect_value(t, gb.screen_pixel(&b, 2, 1), 1)      // but it shows where the background is 0
}