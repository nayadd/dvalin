package gb

import "core:fmt"
import rl "vendor:raylib"

LCDC        :: 0x40
SCY         :: 0x42
SCX         :: 0x43
DMA         :: 0x46
BGP         :: 0x47
OBP0        :: 0x48
OBP1        :: 0x49
SCREEN_W    :: 160
SCREEN_H    :: 144
SCALE       :: 4
STAT        :: 0x41 
LYC         :: 0x45
WY          :: 0x4A
WX          :: 0x4B

GREEN_COLORS :: [4]rl.Color{
        {224, 248, 208, 255},
        {136, 192, 112, 255},
        { 52, 104,  86, 255},
        {  8,  24,  32, 255},
    }

BW_COLORS :: [4]rl.Color{
        {255, 255, 255, 255},
        {170, 170, 170, 255},
        { 85, 85,  85, 255},
        {  0,  0,  0, 255},
    }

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

    return map_pixel(b, 0x08, px, py)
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

draw_screen :: proc(b: ^Bus, green_palette := true) {
    colors := green_palette ? GREEN_COLORS : BW_COLORS
    for y in 0..<SCREEN_H{
        for x in 0..<SCREEN_W{
            rl.DrawRectangle(i32(x * SCALE),i32(y * SCALE), SCALE, SCALE, colors[b.screen[y][x]])
        }
    }
}

ppu_tick :: proc(b: ^Bus, cycles: int){
    if (b.io[LCDC] & 0x80 == 0) {
        b.io[LY] = 0
        b.ly_cycles = 0
        b.io[STAT]  =  b.io[STAT] & 0xFC  |  0x0
        b.stat_on = false
        return
    }
    old_ly_cycles := b.ly_cycles
    b.ly_cycles += cycles
    if old_ly_cycles < 80 && b.ly_cycles >= 80 && b.io[LY] < 144 { draw_line(b, b.io[LY]) }
    for b.ly_cycles >= 456{
        b.ly_cycles -= 456
        b.io[LY] +=1
        if b.io[LY] == 154 { b.io[LY] = 0 }
        if b.io[LY] == b.io[LYC] {
            b.io[STAT] |= 0x04
        } else {
            b.io[STAT] &= ~u8(0x04)
        }
        if b.io[LY] == 144 { b.io[0x0F] |= 1}
    }
    b.io[STAT]  =  b.io[STAT] & 0xFC  |  ppu_mode(b)
    wire := stat_line(b)
    if wire&& !b.stat_on{
        b.io[0x0F] |= 0x02
    }
    b.stat_on = wire
}

sprite_pixel :: proc(b: ^Bus, i: int, x, y: u8) -> u8 { // the shade of sprite i at a screen pixel, or 0 if it isn't there
    height := sprite_height(b)
    
    oam_y    := b.oam[i*4]
    oam_x    := b.oam[i*4 + 1]
    tile_num := b.oam[i*4 + 2]
    flags    := b.oam[i*4 + 3]

    col := int(x) - (int(oam_x) - 8)
    row := int(y) - (int(oam_y) - 16)

    if !(((col >= 0) && (col <= 7)) && ((row >= 0) && (row < height))){
        return 0
    }

    if (flags & 0x20 != 0 ){
        col = col ~ 7
    }

    if (flags & 0x40 != 0 ){
        row = row ~ (height - 1)
    }
    if height == 16 do tile_num &= 0xFE

    return tile_pixel(b, int(tile_num), u8(col), u8(row))
}

screen_pixel :: proc(b: ^Bus, x, y: u8, sprites: []int) -> u8{
    bg := in_window(b, x,y) ? window_pixel(b, x, y) : bg_pixel(b, x, y)

    bg_shade := palette_shade(b.io[BGP], bg)

    if (b.io[LCDC] & 0x02 == 0) {
        return bg_shade
    }
    best := -1
    best_shade: u8

    for i in sprites { 
        shade := sprite_pixel(b, i, x, y)
        if shade == 0 {continue} // skip see-through pixels
        if best == -1 || b.oam[i*4 + 1] < b.oam[best*4 + 1] {
            best = i
            best_shade = shade
        }
    }
    
    if best == -1 do return bg_shade

    flags := b.oam[best*4 +3]
    if (flags & 0x80 != 0) && (bg !=0){
        return bg_shade 
    } else {
        palette := flags & 0x10 != 0 ? b.io[OBP1] : b.io[OBP0]
        return palette_shade(palette, best_shade)
    }
}

palette_shade :: proc(palette, color: u8) -> u8 {
    return (palette >> (color * 2)) & 0x3
}

draw_line :: proc(b: ^Bus, y: u8) {
    sprites, count := line_sprites(b, y)
    for x in 0..<SCREEN_W {
        b.screen[y][x] = screen_pixel(b, u8(x), y, sprites[:count])
    }
}

map_pixel :: proc(b: ^Bus, map_bit, px, py: u8) -> u8 {
    map_base := b.io[LCDC] & map_bit != 0 ? 0x1C00 : 0x1800

    entry := (u16(py)/8) * 32 + (u16(px)/8) + u16(map_base)
    tile := int(b.vram[entry])
    tile += (b.io[LCDC] & 0x10 == 0) && (tile < 128) ? 256 : 0
        
    return tile_pixel(b, tile, px%8, py%8)
}

in_window :: proc(b: ^Bus, x, y: u8) -> bool{
    if (x + 7 < b.io[WX]) || (y < b.io[WY]) || (b.io[LCDC] & 0x20 == 0) do return false
    return true
}

window_pixel :: proc(b: ^Bus, x, y: u8) -> u8 {
    px := x + 7 - b.io[WX]
    py := y - b.io[WY]

    return map_pixel(b, 0x40, px, py)
}

sprite_height :: proc(b: ^Bus) -> int{
    return b.io[LCDC] & 0x04 !=0 ? 16 : 8
}

line_sprites :: proc(b: ^Bus, y: u8) -> ([10]int, int){
    list:    [10]int
    count  := 0
    height := sprite_height(b)

    for i in 0..<40 {
        row := int(y) - (int(b.oam[i*4]) - 16)

        if row >= 0 && row < height {
            list[count] = i 
            count += 1
            if count == 10 do break
        }
    }

    return list, count
}

ppu_mode :: proc(b: ^Bus) -> u8 {
    if b.io[LY] >=144 &&  b.io[LY] <= 153 do return 1

    cycles := b.ly_cycles

    switch cycles {
        case 0..=79:    return 2
        case 80..=251:  return 3
        case:           return 0
    }
}

stat_line :: proc(b: ^Bus) -> bool {
    last_bits := b.io[STAT] & 0x03
    switch last_bits {
        case 0: if b.io[STAT] & 0x08 != 0 do return true
        case 1: if b.io[STAT] & 0x10 != 0 do return true
        case 2: if b.io[STAT] & 0x20 != 0 do return true
    }

    return b.io[STAT] & 0x04 != 0 && b.io[STAT] & 0x40 != 0
}