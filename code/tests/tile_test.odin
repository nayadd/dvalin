package tests
import "core:testing"
import gb ".."

// The example tile from Pan Docs' "Tile Data" page.
EXAMPLE_TILE :: [16]u8{
	0x3C, 0x7E, 0x42, 0x42, 0x42, 0x42, 0x42, 0x42,
	0x7E, 0x5E, 0x7E, 0x0A, 0x7C, 0x56, 0x38, 0x7C,
}

// What it looks like: one shade (0-3) per pixel.
EXAMPLE_PIXELS :: [8][8]u8{
	{0, 2, 3, 3, 3, 3, 2, 0},
	{0, 3, 0, 0, 0, 0, 3, 0},
	{0, 3, 0, 0, 0, 0, 3, 0},
	{0, 3, 0, 0, 0, 0, 3, 0},
	{0, 3, 1, 3, 3, 3, 3, 0},
	{0, 1, 1, 1, 3, 1, 3, 0},
	{0, 3, 1, 3, 1, 3, 2, 0},
	{0, 2, 3, 3, 3, 2, 0, 0},
}

// Writes the example tile through the bus, at a VRAM address.
put_tile :: proc(b: ^gb.Bus, addr: u16) {
	tile := EXAMPLE_TILE
	for v, i in tile do gb.bus_write(b, addr + u16(i), v)
}

@(test)
tile_pixel_test :: proc(t: ^testing.T) {
	b: gb.Bus
	put_tile(&b, 0x8000) // tile 0
	want := EXAMPLE_PIXELS
	for y in u8(0)..<8 {
		for x in u8(0)..<8 {
			got := gb.tile_pixel(&b, 0, x, y)
			testing.expectf(t, got == want[y][x], "pixel x=%d y=%d: expected %d, got %d", x, y, want[y][x], got)
		}
	}
}

@(test)
tile_number_test :: proc(t: ^testing.T) {
	b: gb.Bus
	put_tile(&b, 0x8010) // tile 1: 16 bytes after tile 0
	put_tile(&b, 0x8FF0) // tile 255
	testing.expect_value(t, gb.tile_pixel(&b, 1, 1, 0), 2)
	testing.expect_value(t, gb.tile_pixel(&b, 1, 3, 7), 3)
	testing.expect_value(t, gb.tile_pixel(&b, 255, 2, 4), 1)
	testing.expect_value(t, gb.tile_pixel(&b, 0, 1, 0), 0) // tile 0 is still empty
}