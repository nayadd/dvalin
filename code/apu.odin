package gb

import rl "vendor:raylib"
AUDIO_BUFFER :: 1600
NR10 :: 0x10
NR11 :: 0x11
NR12 :: 0x12
NR13 :: 0x13
NR14 :: 0x14

NR21 :: 0x16
NR22 :: 0x17
NR23 :: 0x18
NR24 :: 0x19

NR30 :: 0x1A
NR31 :: 0x1B
NR32 :: 0x1C
NR33 :: 0x1D
NR34 :: 0x1E

NR41 :: 0x20
NR42 :: 0x21
NR43 :: 0x22
NR44 :: 0x23

NR50 :: 0x24
NR51 :: 0x25
NR52 :: 0x26

WAVE :: 0x30

Pulse :: struct { 
   timer:     int,
   step:      u8,
   volume:    u8,
   env_timer: int,
   on:        bool,
   length:    int,
   lfsr:      u16
}

pulse_tick :: proc(p: ^Pulse, period: int, cycles: int) {
    cps := (2048 - period) * 4
    p.timer += cycles

    for p.timer >= cps {
        p.timer -= cps
        p.step = (p.step +1) % 8
    }
}

pulse_level :: proc(p: Pulse, duty: u8) -> u8 {
    if p.on == false do return 0 
    shapes := [4]u8{0b0000_0001, 0b1000_0001, 0b1000_0111, 0b0111_1110}

    return ((shapes[duty] >> (7 - p.step)) & 1) * p.volume
}

apu_tick :: proc(b: ^Bus, cycles: int){
    b.seq_cycles += cycles
    for b.seq_cycles >= 8192 {
        b.seq_cycles -= 8192
        b.seq_step += 1
        if b.seq_step > 7 do b.seq_step = 0
        if b.seq_step == 0 {
            pulse_envelope(&b.ch1, b.io[NR12]) 
            pulse_envelope(&b.ch2, b.io[NR22])
            pulse_envelope(&b.ch4, b.io[NR42])
        }
        if b.seq_step %2 == 0 {
            pulse_length(&b.ch1, b.io[NR14] & 0x40 != 0)
            pulse_length(&b.ch2, b.io[NR24] & 0x40 != 0)
            pulse_length(&b.ch3, b.io[NR34] & 0x40 != 0)
            pulse_length(&b.ch4, b.io[NR44] & 0x40 != 0)
        }
        if b.seq_step % 4 == 2 do sweep_tick(b)
    }

    period := pulse_period(b.io[NR13], b.io[NR14])
    pulse_tick(&b.ch1, period, cycles)
    
    period = pulse_period(b.io[NR23], b.io[NR24])
    pulse_tick(&b.ch2, period, cycles)

    period = pulse_period(b.io[NR33], b.io[NR34])
    wave_tick(&b.ch3, period, cycles)

    noise_tick(&b.ch4, b.io[NR43], cycles)

    b.sample_cycles += cycles * 800
    for b.sample_cycles >= 70224{
        b.sample_cycles -= 70224
        if b.sample_count < len(b.samples){
            levels := [4]u8{
            pulse_level(b.ch1, b.io[NR11] >> 6),
            pulse_level(b.ch2, b.io[NR21] >> 6),
            wave_level(b.ch3, b.io[WAVE:WAVE + 16], (b.io[NR32] >> 5)&0x3),
            noise_level(b.ch4)
            }
            b.samples[b.sample_count]  = mix(levels, b.io[NR50], b.io[NR51])
            b.sample_count += 1
        }
        
    }
}

pulse_period :: proc(low, high: u8) -> int {
    return int(high & 0x07) << 8 | int(low)
}

pulse_trigger :: proc(p: ^Pulse, envelope: u8) {
    p.volume = envelope >> 4
    p.timer = 0
    p.env_timer = 0
    p.on = envelope & 0xF8 != 0
    if p.length == 0 do p.length = 64
}

play_samples :: proc(cpu: ^Cpu, stream: rl.AudioStream){
    b := cpu.bus
    for rl.IsAudioStreamProcessed(stream){
        for b.sample_count < AUDIO_BUFFER{ run_frame(cpu) }
        rl.UpdateAudioStream(stream, &b.samples, AUDIO_BUFFER)
        copy(b.samples[:], b.samples[AUDIO_BUFFER:b.sample_count])
        b.sample_count -= AUDIO_BUFFER
    }
}

pulse_envelope :: proc(p: ^Pulse, envelope: u8) {
    pace := int(envelope & 0x7)
    
    if pace == 0 do return            // 1. no fade
    p.env_timer += 1                  // 2. count this tick
    if p.env_timer < pace do return   // 3. not yet
    p.env_timer = 0                   // 4. start again

    if envelope & 0x8 != 0 {
        if p.volume < 15 do p.volume += 1
    } 
    else {
        if p.volume > 0 do p.volume -=1
    }

}

pulse_length :: proc(p: ^Pulse, enabled: bool){
    if !enabled || p.length == 0 do return 
    p.length -= 1
    if p.length == 0 do p.on = false
}

sweep_period :: proc(period: int, sweep: u8) -> int {
    step := sweep & 0x07
    direction := sweep & 0x8

    change := period >> step

    next := direction != 0 ? period - change : period + change

    return next
}

sweep_tick :: proc(b: ^Bus){
    pace := int(b.io[NR10] >> 4 & 0x7)
    step := int(b.io[NR10]) & 0x7

    if pace == 0 do return              // 1. no sweep
    b.sweep_timer += 1                  // 2. count this tick
    if b.sweep_timer < pace do return   // 3. not yet
    b.sweep_timer = 0                   // 4. start again

    period := pulse_period(b.io[NR13], b.io[NR14])
    next := sweep_period(period, b.io[NR10])

    if next > 2047 {
        b.ch1.on=false
    }else{
        if step != 0 {
           b.io[NR13] = u8(next & 0xFF)
           b.io[NR14] = b.io[NR14] & 0xF8 | u8(next >> 8) 
        } 
    }
} 

wave_tick :: proc(p: ^Pulse, period: int, cycles: int){
    cps := (2048 - period) * 2
    p.timer += cycles

    for p.timer >= cps {
        p.timer -= cps
        p.step = (p.step +1) % 32
    }
}

wave_level :: proc(p: Pulse, wave: []u8, volume: u8) -> u8 {
    if p.on == false || volume == 0 do return 0 
    pair := wave[p.step / 2]
    level: u8

    if p.step % 2 == 0 {
        level = pair >> 4
    } else {
        level = pair & 0x0F
    }

    return level >> (volume - 1)

}

wave_trigger :: proc(p: ^Pulse, dac: u8) {
    p.timer = 0
    p.step = 0
    p.on = dac & 0x80 != 0
    if p.length == 0 do p.length = 256
}

noise_period :: proc(v: u8) -> int {
    divider := int(v & 0x7)
    shift := v >> 4

    base := divider == 0 ? 8 : divider * 16

    return base << shift
}

noise_shift :: proc(bits: u16, short: bool) -> u16 {
    first_bits := bits & 0x03

    new_bit :u16 = (first_bits ==0 || first_bits==3) ? 0b1 :0b0

    next := bits
    next |= new_bit<<15

    if short{
        next = next&0xFF7F
        next |= new_bit<<7
    }

    return next>>1
}

noise_tick :: proc(p: ^Pulse, v: u8, cycles: int){
    cps := noise_period(v)
    p.timer += cycles

    for p.timer >= cps {
        p.timer -= cps
        p.lfsr = noise_shift(p.lfsr,v&0x8!=0)
    }
} 

noise_level :: proc(p: Pulse) -> u8{
    if p.on && p.lfsr & 0x1 !=0 {
        return p.volume
    }

    return 0
} 

sound_status :: proc(b: ^Bus) -> u8{
    status :u8 = b.io[NR52] & 0x80 
    status |= 0x70

    if b.ch1.on do status |= 0x01
    if b.ch2.on do status |= 0x02
    if b.ch3.on do status |= 0x04
    if b.ch4.on do status |= 0x08

    return status
} 

sound_power :: proc(b: ^Bus, v: u8) {
   power := v & 0x80 
   b.io[NR52] = power

   if power !=0 do return

   for r in NR10 ..=NR51 {
        b.io[r] = 0
   }

   b.ch1.on = false
   b.ch2.on = false
   b.ch3.on = false
   b.ch4.on = false

}

mix :: proc(levels: [4]u8, volume: u8, panning: u8) -> [2]f32 {
    left :int =0 
    right :int =0 
    for level, i in levels {
        if panning >> uint(i) & 1 != 0 do right += int(level)
        if panning >> uint(i+4) & 1 != 0 do left += int(level)
    }

    right_modifier := int(volume & 0x7) +1
    left_modifier := int(volume >> 4 & 0x7) + 1

    right_vol:= f32(right * right_modifier)
    left_vol:= f32(left * left_modifier)

    return {left_vol/480, right_vol/480}
}

