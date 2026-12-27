package gb

import rl "vendor:raylib"

AUDIO_BUFFER :: 1600
NR21 :: 0x16
NR22 :: 0x17
NR23 :: 0x18
NR24 :: 0x19

Pulse :: struct { 
   timer:     int,
   step:      u8,
   volume:    u8,
   env_timer: int,
   on:        bool,
   length:    int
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
        if b.seq_step == 0 do pulse_envelope(&b.ch2, b.io[NR22])
        if b.seq_step %2 == 0  do pulse_length(&b.ch2, b.io[NR24] & 0x40 != 0)
    }
    period := int(b.io[NR24] & 0x07) << 8 | int(b.io[NR23])
    pulse_tick(&b.ch2, period, cycles)
    b.sample_cycles += cycles * 800
    for b.sample_cycles >= 70224{
        b.sample_cycles -= 70224
        if b.sample_count < len(b.samples){
            level := pulse_level(b.ch2, b.io[NR21] >> 6)
            b.samples[b.sample_count] = f32(level) / 60
            b.sample_count += 1
        }
        
    }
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
