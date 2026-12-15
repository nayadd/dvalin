package gb

import "core:fmt"

tile_pixel :: proc(b: ^Bus, tile: u8, x, y: u8) -> u8{ // It returns the shade, 0 to 3
    addr := u16(tile) * 16 + u16(y)*2
    low_byte := b.vram[addr]
    high_byte := b.vram[addr+1]


    bit := 7-x
    lo := (low_byte >> bit) & 1
    hi := (high_byte >> bit) & 1

    return (hi << 1) | lo
}

print_tile :: proc(b: ^Bus, tile: u8){
    shades := [4]string{" ", ".", "o", "#"}
    for y in 0..<8{
        for x in 0..<8{
            fmt.print(shades[tile_pixel(b, tile, u8(x), u8(y))])
        }
        fmt.println()
    }
}

