package gb

Mapper :: enum { MBC1, MBC3, MBC5 }

mapper :: proc(rom: []u8) -> Mapper{
    if len(rom) <= 0x0147 do return .MBC1
    switch rom[0x0147] {
        case 0x0F..=0x13: return .MBC3
        case 0x19..=0x1E: return .MBC5
        case:             return .MBC1

    }
}

rom_bank_mask :: proc(m: Mapper) -> u8{
    switch m{
        case .MBC1: return 0x1F
        case .MBC3: return 0x7F
        case .MBC5: return 0xFF
    }

    return 0x1F
}

select_rom_bank :: proc(b: ^Bus, addr: u16, v: u8) {
    m := mapper(b.rom)
    if addr >= 0x3000 && m == .MBC5 {
        b.rom_bank = u16(v & 0x1) << 8 | (b.rom_bank & 0xFF)
        return
    }

    b.rom_bank = b.rom_bank & 0x100 | u16(v & rom_bank_mask(m))
}

ram_bank_mask :: proc(m: Mapper) -> u8 {
    if m == .MBC5 do return 0x0F
    return 0x03
}

ram_size :: proc(rom: []u8) -> int {
    if len(rom) <= 0x0149 do return 0x8000
    switch rom[0x149] {
        case 0x02:    return 0x2000
        case 0x03:    return 0x8000
        case 0x04:    return 0x20000
        case 0x05:    return 0x10000
        case:         return 0x8000
    }

}


// Byte at 0149	    RAM	        Size
// 02	            1 bank	    0x2000
// 03	            4 banks	    0x8000
// 04	            16 banks	0x20000
// 05	            8 banks	    0x10000


// Return the size from the table. 
// For any other value, and for a ROM too short to have that byte, return 0x8000, the size you've used so far.