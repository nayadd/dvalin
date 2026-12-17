package gb

import "core:os"
import "core:fmt"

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


        b := Bus{rom = data[:]}
        cpu := Cpu{bus = &b}
        cpu.r.pc = 0x0100
        cpu.r.sp = 0xFFFE

        for i in 0..<10000000{
            timer_tick(&b, step(&cpu))
            if cpu.bus.io[0x02] == 0x81 {
                fmt.print(rune(cpu.bus.io[0x01]))
            }
            cpu.bus.io[0x02] = 0
        }
        // print_tile(&b, 0x50)
        print_screen(&b)
    }
    
    return
}