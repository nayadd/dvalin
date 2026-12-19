package gb

// b.buttons: one bit per button, 1 = pressed. The d-pad is the low 4 bits, the buttons the high 4.
RIGHT  :: 0x01
LEFT   :: 0x02
UP     :: 0x04
DOWN   :: 0x08
A      :: 0x10
B      :: 0x20
SELECT :: 0x40
START  :: 0x80

joypad_read :: proc(b: ^Bus) -> u8{
    dpad := b.buttons & 0x0F
    btns := b.buttons >> 4
    sel := b.io[0] & 0x30
    low: u8 = 0x0F

    if sel & 0x10 == 0{
        low &= ~dpad
    }

    if sel & 0x20 == 0{
        low &= ~btns
    }

    return 0xC0 | sel | low
}