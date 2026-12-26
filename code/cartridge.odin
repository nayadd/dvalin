package gb

Mapper :: enum { MBC1, MBC3 }

mapper :: proc(rom: []u8) -> Mapper{
    if len(rom) <= 0x0147 do return .MBC1
    switch rom[0x0147] {
        case 0x0F..=0x13: return .MBC3
        case:             return .MBC1
    }
}

rom_bank_mask :: proc(m: Mapper) -> u8{
    switch m{
        case .MBC1: return 0x1F
        case .MBC3: return 0x7F
    }

    return 0x1F
}