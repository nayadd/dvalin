package tests
import "core:testing"
import gb ".."

// Tiles 4 and 5: each row of 8 pixels has its own shade pattern, so no two rows of the 16 look the same.
tall_scene :: proc(b: ^gb.Bus) {
	b.io[LCDC] = 0x97                                       // like 0x93, plus bit 2: tall sprites
	for i in 0..<32 do b.vram[4*16 + i] = u8(i * 7 + 1)
}

// What row 0 to 15 of the tall sprite should look like at column x.
tall_pixel :: proc(b: ^gb.Bus, x, row: int) -> u8 {
	return gb.tile_pixel(b, row < 8 ? 4 : 5, u8(x), u8(row % 8))
}

@(test)
sprite_height_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0xFB                                       // everything on except bit 2
	testing.expect_value(t, gb.sprite_height(&b), 8)
	b.io[LCDC] = 0x04                                       // only bit 2
	testing.expect_value(t, gb.sprite_height(&b), 16)
}

@(test)
tall_sprite_test :: proc(t: ^testing.T) {
	b: gb.Bus
	tall_scene(&b)
	put_sprite(&b, 0, 20, 30, 4)
	put_sprite(&b, 1, 20, 30, 5)                            // an odd number: bit 0 is ignored, so it's the same sprite
	for y in 0..<16 do for x in 0..<8 {
		want := tall_pixel(&b, x, y)
		even := gb.sprite_pixel(&b, 0, u8(20 + x), u8(30 + y))
		odd := gb.sprite_pixel(&b, 1, u8(20 + x), u8(30 + y))
		testing.expectf(t, even == want, "tile 4, x=%d row=%d: expected %d, got %d", x, y, want, even)
		testing.expectf(t, odd == want, "tile 5, x=%d row=%d: expected %d, got %d", x, y, want, odd)
	}
	for x in 0..<8 {                                        // nothing above it or below it
		testing.expect_value(t, gb.sprite_pixel(&b, 0, u8(20 + x), 29), 0)
		testing.expect_value(t, gb.sprite_pixel(&b, 0, u8(20 + x), 46), 0)
	}
}

@(test)
tall_flip_test :: proc(t: ^testing.T) {
	b: gb.Bus
	tall_scene(&b)
	put_sprite(&b, 0, 0, 0, 4, 0x40)                        // Y flip: the whole sprite, so tile 5 is on top
	put_sprite(&b, 1, 0, 0, 4, 0x20)                        // X flip: the tiles stay where they are
	for y in 0..<16 do for x in 0..<8 {
		fy := gb.sprite_pixel(&b, 0, u8(x), u8(y))
		fx := gb.sprite_pixel(&b, 1, u8(x), u8(y))
		testing.expectf(t, fy == tall_pixel(&b, x, 15 - y), "Y flip, x=%d row=%d: expected %d, got %d", x, y, tall_pixel(&b, x, 15 - y), fy)
		testing.expectf(t, fx == tall_pixel(&b, 7 - x, y), "X flip, x=%d row=%d: expected %d, got %d", x, y, tall_pixel(&b, 7 - x, y), fx)
	}
}

@(test)
small_sprite_test :: proc(t: ^testing.T) {
	b: gb.Bus
	tall_scene(&b)
	b.io[LCDC] = 0x93                                       // small again: tile 5 is a tile of its own
	put_sprite(&b, 0, 0, 0, 5)
	for y in 0..<8 do for x in 0..<8 {
		testing.expect_value(t, gb.sprite_pixel(&b, 0, u8(x), u8(y)), tall_pixel(&b, x, 8 + y))
	}
	testing.expect_value(t, gb.sprite_pixel(&b, 0, 0, 8), 0)
}