package gb

import "core:fmt"
import "core:os"
import "core:strings"
has_battery :: proc(rom: []u8) -> bool{
    if len(rom) <= 0x0147 do return false
    switch rom[0x0147] {
        case 0x03, 0x13, 0x1B, 0x0F, 0x10, 0x1E: return true
        case                                   : return false
    }
}

save_path :: proc(rom_path: string) -> string{
    rom := strings.trim_suffix(rom_path, ".gb")

    return strings.concatenate({rom, ".sav"})

}

load_save :: proc(b: ^Bus, path: string) {
    data, err := os.read_entire_file(path, context.allocator)

    if err != nil do return
    defer delete(data, context.allocator)

    copy(b.eram[:], data) 
}

write_save :: proc(b: ^Bus, path: string){
    err := os.write_entire_file(path, b.eram[:ram_size(b.rom)])

    if err != nil{
        fmt.eprintfln("Error saving %v: %v", path, err)
    }
}