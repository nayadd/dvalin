package tests
import "core:testing"
import gb ".."

// One pixel of the screen, with the sprites of its line.
pixel_at :: proc(b: ^gb.Bus, x, y: u8) -> u8 {
	list, count := gb.line_sprites(b, y)
	return gb.screen_pixel(b, x, y, list[:count])
}

@(test)
line_sprites_test :: proc(t: ^testing.T) {
	b: gb.Bus
	_, count := gb.line_sprites(&b, 0)                      // all 40 are at Y 0: above the screen
	testing.expect_value(t, count, 0)
	put_sprite(&b, 5, 10, 50, 1)
	put_sprite(&b, 9, 100, 47, 1)
	put_sprite(&b, 39, -8, 50, 1)                           // hidden at the left, but it still counts
	list: [10]int
	list, count = gb.line_sprites(&b, 50)
	testing.expect_value(t, count, 3)
	testing.expect_value(t, list[0], 5)                     // in the order of the sprite list
	testing.expect_value(t, list[1], 9)
	testing.expect_value(t, list[2], 39)
	_, count = gb.line_sprites(&b, 57)                      // the last row of 5 and 39, below 9
	testing.expect_value(t, count, 2)
	_, count = gb.line_sprites(&b, 58)
	testing.expect_value(t, count, 0)
	b.io[LCDC] = 0x04                                       // tall: 8 rows more
	_, count = gb.line_sprites(&b, 58)
	testing.expect_value(t, count, 3)
	_, count = gb.line_sprites(&b, 65)
	testing.expect_value(t, count, 2)
	_, count = gb.line_sprites(&b, 66)
	testing.expect_value(t, count, 0)
}

@(test)
ten_sprites_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	for i in 0..<16 do b.vram[i] = 0                        // an empty background
	for i in 0..<12 do put_sprite(&b, i, i * 10, 20, 1)     // twelve side by side
	list, count := gb.line_sprites(&b, 20)
	testing.expect_value(t, count, 10)
	testing.expect_value(t, list[9], 9)
	gb.draw_line(&b, 20)
	testing.expect_value(t, b.screen[20][0], 1)             // the first
	testing.expect_value(t, b.screen[20][90], 1)            // the tenth
	testing.expect_value(t, b.screen[20][100], 0)           // the eleventh is gone
	testing.expect_value(t, b.screen[20][110], 0)
}

@(test)
left_sprite_wins_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sprite_scene(&b)
	put_sprite(&b, 0, 34, 20, 1)                            // shade 1
	put_sprite(&b, 1, 30, 20, 2)                            // shade 2, further left
	testing.expect_value(t, pixel_at(&b, 31, 20), 2)
	testing.expect_value(t, pixel_at(&b, 35, 20), 2)        // both are here: the left one wins
	testing.expect_value(t, pixel_at(&b, 39, 20), 1)
	put_sprite(&b, 1, 34, 20, 2)
	testing.expect_value(t, pixel_at(&b, 35, 20), 1)        // the same X: the first in the list wins
	put_sprite(&b, 1, 30, 20, 2, 0x80)                      // the winner goes behind the background...
	testing.expect_value(t, pixel_at(&b, 35, 20), 3)        // ...so that's what you see, and not sprite 0
}