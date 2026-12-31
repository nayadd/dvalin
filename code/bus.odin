package gb

DIV  :: 0x04
TIMA :: 0x05
TMA  :: 0x06
TAC  :: 0x07
LY   :: 0x44

Bus :: struct{
    rom:           []u8,
    vram:          [0x2000]u8,  // 8kb
    eram:          [0x20000]u8, // 128k
    wram:          [0x2000]u8,  // 8kb
    oam:           [0xA0]u8,   // 160b
    io:            [0x80]u8,   // 128b 
    hram:          [0x7F]u8,   // 127b
    ie:            u8,         // 1b,
    div_cycles:    int,        // cycles not yet turned into a DIV tick
    tima_cycles:   int,        // cycles not yet turned into a TIMA tick
    ly_cycles:     int,
    buttons:       u8,         // buttons being pressed
    rom_bank:      u16,
    screen:        [SCREEN_H][SCREEN_W]u8,
    ram_enabled:   bool,
    ram_bank:      u8,
    ch1:           Pulse,
    ch2:           Pulse,
    ch3:           Pulse,
    ch4:           Pulse,
    sample_cycles: int, 
    samples:       [4096][2]f32,
    sample_count:  int,
    seq_cycles:    int,
    seq_step:      int,
    sweep_timer:   int
}

bus_read :: proc(b: ^Bus, addr: u16) -> u8 {
    switch addr{
        case 0x0000..=0x3FFF: if int(addr) < len(b.rom) do return b.rom[addr]
        case 0x4000..=0x7FFF: bank := int(b.rom_bank)
                              cartridge := mapper(b.rom)
                              if bank == 0 && cartridge != .MBC5 do bank = 1
                              offset := bank * 0x4000 + int(addr - 0x4000)
                              if offset < len(b.rom) do return b.rom[offset]
        case 0x8000..=0x9FFF: return b.vram[addr - 0x8000]
        case 0xA000..=0xBFFF: if b.ram_enabled {
                                offset := int(b.ram_bank) * 0x2000 + int(addr - 0xA000) 
                                return b.eram[offset]
                              }
                              return 0xFF
        case 0xC000..=0xDFFF: return b.wram[addr - 0xC000]
        case 0xE000..=0xFDFF: return b.wram[addr - 0xE000]
        case 0xFF00         : return joypad_read(b)        
        case 0xFE00..=0xFE9F: return b.oam[addr - 0xFE00]
        case 0xFF26:          return sound_status(b)
        case 0xFF00..=0xFF7F: return b.io[addr - 0xFF00]
        case 0xFF80..=0xFFFE: return b.hram[addr - 0xFF80]
        case 0xFFFF: return b.ie
        
    }

    return 0xFF
}

bus_write :: proc(b: ^Bus, addr: u16, v:u8) {
    switch addr{
        case 0x2000..=0x3FFF: m := mapper(b.rom)
                              select_rom_bank(b, addr, v)
        case 0x0000..=0x1FFF: b.ram_enabled = v & 0xF == 0xA
        case 0x4000..=0x5FFF: m := mapper(b.rom)
                              b.ram_bank = v & ram_bank_mask(m)
        case 0x6000..=0x7FFF: // MBC banks 
        case 0x8000..=0x9FFF: b.vram[addr - 0x8000] = v
        case 0xA000..=0xBFFF: if b.ram_enabled { 
                                offset := int(b.ram_bank) * 0x2000 + int(addr - 0xA000) 
                                b.eram[offset] = v
                              }
        case 0xC000..=0xDFFF: b.wram[addr - 0xC000] = v
        case 0xE000..=0xFDFF: b.wram[addr - 0xE000] = v 
        case 0xFF00         : b.io[0] = v & 0x30     
        case 0xFE00..=0xFE9F: b.oam[addr - 0xFE00] = v
        case 0xFF04:          b.io[DIV] = 0
                              b.div_cycles = 0
        case 0xFF11:          b.io[NR11] = v
                              b.ch1.length = 64 - int(v & 0x3F)
        case 0xFF12:          b.io[NR12] = v
                              if v & 0xF8 == 0 do b.ch1.on = false   
        case 0xFF14:          b.io[NR14] = v
                              if v & 0x80 != 0 {
                                pulse_trigger(&b.ch1, b.io[NR12])
                                b.sweep_timer = 0
                              }                                                        
        case 0xFF16:          b.io[NR21] = v
                              b.ch2.length = 64 - int(v & 0x3F)
        case 0xFF17:          b.io[NR22] = v
                              if v & 0xF8 == 0 do b.ch2.on = false
        case 0xFF19:          b.io[NR24] = v
                              if v & 0x80 != 0 do pulse_trigger(&b.ch2, b.io[NR22])
        case 0xFF1A:          b.io[NR30] = v
                              if v & 0x80 == 0 do b.ch3.on = false 
        case 0xFF1B:          b.io[NR31] = v
                              b.ch3.length = 256 - int(v)
        case 0xFF1E:          b.io[NR34] = v
                              if v & 0x80 != 0 do wave_trigger(&b.ch3, b.io[NR30])
        case 0xFF20:          b.io[NR41] = v
                              b.ch4.length = 64 - int(v & 0x3F)
        case 0xFF21:          b.io[NR42] = v
                              if v & 0xF8 == 0 do b.ch4.on = false
        case 0xFF23:          b.io[NR44] = v
                              if v & 0x80 != 0 {
                                                pulse_trigger(&b.ch4, b.io[NR42])
                                                b.ch4.lfsr = 0                       
                                                }
        case 0xFF26:          sound_power(b, v)                                        
        case 0xFF41:          b.io[STAT] = (v & 0x78) | (b.io[STAT] & 0x07)
        case 0xFF44:
        case 0xFF46:          b.io[addr - 0xFF00] = v
                              source := u16(v) << 8
                              for i in 0..<160 {
                                b.oam[i] = bus_read(b, source + u16(i))
                              }    
        case 0xFF00..=0xFF7F: b.io[addr - 0xFF00] = v
        case 0xFF80..=0xFFFE: b.hram[addr - 0xFF80] = v
        case 0xFFFF: b.ie = v
        
    }
}

bus_read16 :: proc(b: ^Bus, addr: u16) -> u16 {
    lo := bus_read(b, addr)
    hi := bus_read(b, addr +1)

    return u16(hi) << 8 | u16(lo)
}

bus_write16 :: proc(b: ^Bus, addr: u16, v:u16) {
    bus_write(b, addr, u8(v))
    bus_write(b, addr+1, u8(v >> 8))
}

timer_tick :: proc(b: ^Bus, cycles: int){
    b.div_cycles += cycles
    for b.div_cycles >= 256 {
        b.div_cycles -=256
        b.io[DIV] +=1
    }
    
    if b.io[TAC] & 0x04 ==0 {return}
    periods := [4]int{1024, 16, 64, 256}
    period := periods[b.io[TAC] & 3]
    b.tima_cycles += cycles
    for b.tima_cycles >= period{
        b.tima_cycles -= period
        if b.io[TIMA] == 0xFF{
            b.io[TIMA] = b.io[TMA]
            b.io[0x0F] |= 0x04
        }else{
            b.io[TIMA] += 1
        }
    }
}