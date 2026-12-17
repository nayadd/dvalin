package gb

import "core:fmt"
import rl "vendor:raylib"

LCDC        :: 0x40
SCY         :: 0x42
SCX         :: 0x43
SCREEN_W    :: 160
SCREEN_H    :: 144
SCALE       :: 4

tile_pixel :: proc(b: ^Bus, tile: int, x, y: u8) -> u8{ // It returns the shade, 0 to 3
    addr := u16(tile) * 16 + u16(y)*2
    low_byte := b.vram[addr]
    high_byte := b.vram[addr+1]


    bit := 7-x
    lo := (low_byte >> bit) & 1
    hi := (high_byte >> bit) & 1

    return (hi << 1) | lo
}

bg_pixel :: proc(b: ^Bus, x, y: u8) -> u8{
    px := x + b.io[SCX]
    py := y + b.io[SCY]

    map_base := b.io[LCDC] & 0x08 != 0 ? 0x1C00 : 0x1800

    entry := (u16(py)/8) * 32 + (u16(px)/8) + u16(map_base)
    tile := int(b.vram[entry])
    tile += (b.io[LCDC] & 0x10 == 0) && (tile < 128) ? 256 : 0
        
    return tile_pixel(b, tile, px%8, py%8)
}


print_tile :: proc(b: ^Bus, tile: u8){
    shades := [4]string{" ", ".", "o", "#"}
    for y in 0..<8{
        for x in 0..<8{
            fmt.print(shades[tile_pixel(b, int(tile), u8(x), u8(y))])
        }
        fmt.println()
    }
}

print_screen ::proc(b: ^Bus) {
    shades := [4]string{" ", ".", "o", "#"}
    for y in 0..<SCREEN_H{
        for x in 0..<SCREEN_W{
            fmt.print(shades[bg_pixel(b, u8(x), u8(y))])
        }
        fmt.println()
    }
}

draw_screen :: proc(b: ^Bus) {
    colors := [4]rl.Color{
        {224, 248, 208, 255},
        {136, 192, 112, 255},
        { 52, 104,  86, 255},
        {  8,  24,  32, 255},
    }
    for y in 0..<SCREEN_H{
        for x in 0..<SCREEN_W{
            rl.DrawRectangle(i32(x * SCALE),i32(y * SCALE), SCALE, SCALE, colors[bg_pixel(b, u8(x), u8(y))])
        }
    }
}

ppu_tick :: proc(b: ^Bus, cycles: int){
    if (b.io[LCDC] & 0x80 == 0) {
        b.io[LY] = 0
        b.ly_cycles = 0 
        return
    }
    b.ly_cycles += cycles
    for b.ly_cycles >= 456{
        b.ly_cycles -= 456
        b.io[LY] +=1
        if b.io[LY] == 154 { b.io[LY] = 0 }
        if b.io[LY] == 144 { b.io[0x0F] |= 1}
    }
}
