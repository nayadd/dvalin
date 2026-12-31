package gb

import "core:os"
import "core:fmt"
import rl "vendor:raylib"

main :: proc() {
    if len(os.args) < 2 {
        fmt.println("missing args")
    }
    else{
        path := os.args[1]
        data, err := os.read_entire_file(path, context.allocator)

        if err != nil {
            fmt.eprintfln("Failed to read file: %v", err)
            return
        }
        defer delete(data, context.allocator)

        green_palette := true
        muted := false
        volume :f32 = 10

        b := Bus{rom = data[:]}
        cpu := Cpu{bus = &b}
        cpu.r.pc = 0x0100
        cpu.r.sp = 0xFFFE
        b.io[NR50] = 0x77
        b.io[NR51] = 0xF3
        b.io[NR52] = 0x80
        b.io[LCDC] = 0x91
        b.io[BGP] = 0xFC
        b.rom_bank = 1

        save := save_path(path)
        defer delete(save)

        if has_battery(b.rom) {
            load_save(&b, save)
        }

        rl.InitWindow(160 * SCALE, 144 * SCALE, "Dvalin")
        defer rl.CloseWindow()

        rl.SetTargetFPS(60)
        
        rl.InitAudioDevice()
        defer rl.CloseAudioDevice()
        
        rl.SetAudioStreamBufferSizeDefault(AUDIO_BUFFER)
        
        stream := rl.LoadAudioStream(48000, 32, 2)
        defer rl.UnloadAudioStream(stream)
        
        rl.PlayAudioStream(stream)
        
        for !rl.WindowShouldClose() {
            b.buttons = read_keys()
            // if b.buttons != 0 do fmt.printfln("%02X", b.buttons) // prints out the buttons pressed
            if rl.IsKeyPressed(.G) do green_palette = !green_palette
            if rl.IsKeyPressed(.M) do muted = !muted
            
            if rl.IsKeyPressed(.MINUS) {muted = false
                                        volume = clamp(volume -1 , 0, 10)}

            if rl.IsKeyPressed(.EQUAL) {muted = false
                                        volume = clamp(volume + 1, 0, 10)}
            rl.SetMasterVolume(muted ? 0 : volume / 10)

            run_frame(&cpu)
            play_samples(&cpu, stream)
            
            // b.io[BGP] = 0x1B // background reversed: dark screen, light text
            // b.io[OBP0] = 0x1B // light letters (0xE4 for dark; 0 makes them invisible)
            // b.io[LCDC] |= 0x02     // sprites on

            // for letter, i in "dvalin - ddayan" {
            //     b.oam[i*4]     += 1
            //     b.oam[i*4 + 1] =  28 + (u8(i)*8)
            //     b.oam[i*4 + 2] = u8(letter)
            // }
            rl.BeginDrawing()
            draw_screen(&b, green_palette)
            rl.EndDrawing()
        }

       if has_battery(b.rom) do write_save(&b, save) 
    }
    
    return
}

run_frame :: proc(cpu: ^Cpu) -> int{
    cycles := 0
    for cycles < 70224{
        c := step(cpu)
        timer_tick(cpu.bus, c)
        ppu_tick(cpu.bus, c)
        apu_tick(cpu.bus, c)
        cycles += c
        if cpu.bus.io[0x02] == 0x81 {
            fmt.print(rune(cpu.bus.io[0x01]))
        }
        cpu.bus.io[0x02] = 0
    }
    return cycles
}

read_keys :: proc() -> u8 {
    buttons: u8 = 0
    if rl.IsKeyDown(.RIGHT) do buttons |= RIGHT
    if rl.IsKeyDown(.LEFT) do buttons |= LEFT
    if rl.IsKeyDown(.UP) do buttons |= UP
    if rl.IsKeyDown(.DOWN) do buttons |= DOWN

    if rl.IsKeyDown(.X) do buttons |= A
    if rl.IsKeyDown(.Z) do buttons |= B

    if rl.IsKeyDown(.BACKSPACE) do buttons |= SELECT
    if rl.IsKeyDown(.ENTER) do buttons |= START

    return buttons
}