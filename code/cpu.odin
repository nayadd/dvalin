package gb
import "core:fmt"
import "core:c"

Registers :: struct {
    a: u8,
    f: Flags,
    b: u8,
    c: u8,
    d: u8, 
    e: u8, 
    h: u8, 
    l: u8,
    sp: u16,
    pc: u16
}

Flags :: bit_field u8 { 
    _: u8   | 4, // low nibble, always zero
    c: bool | 1, // bit 4
    h: bool | 1, // bit 5
    n: bool | 1, // bit 6
    z: bool | 1, // bit 7
}

Cpu :: struct { 
    r: Registers,
    bus: ^Bus, 
    halted: bool,
    ime:    bool 
}

get_bc :: proc(r : ^Registers) -> u16 {
    return u16(r.b) << 8 | u16(r.c)
}

set_bc :: proc(r : ^Registers, v: u16){
    r.b = u8(v >> 8)
    r.c = u8(v)
}

get_de :: proc(r : ^Registers) -> u16 {
    return u16(r.d) << 8 | u16(r.e)
}

set_de :: proc(r : ^Registers, v: u16){
    r.d = u8(v >> 8)
    r.e = u8(v)
}

get_hl :: proc(r : ^Registers) -> u16 {
    return u16(r.h) << 8 | u16(r.l)
}

set_hl :: proc(r : ^Registers, v: u16){
    r.h = u8(v >> 8)
    r.l = u8(v)
}

get_af :: proc(r : ^Registers) -> u16 {
    return u16(r.a) << 8 | u16(transmute(u8)r.f)
}

set_af :: proc(r : ^Registers, v: u16){
    r.a = u8(v >> 8)
    r.f = transmute(Flags)u8(v & 0xF0)
}

fetch8 :: proc(cpu: ^Cpu) -> u8{
    val := bus_read(cpu.bus, cpu.r.pc)
    cpu.r.pc +=1
    return val
}

fetch16 :: proc(cpu: ^Cpu) -> u16{
    val := bus_read16(cpu.bus, cpu.r.pc)
    cpu.r.pc +=2
    return val
}

step :: proc(cpu: ^Cpu) -> int{
    interrupts := handle_interrupts(cpu)
    if interrupts !=0 {
        return interrupts
    }
    if cpu.halted {
        return 4 
    }
    pc := cpu.r.pc
    op_code := fetch8(cpu)
    dest := (op_code >> 3) & 7
    source := op_code & 7
    cc :=  (op_code >> 3) & 3
    index16 := (op_code >> 4) & 3

    switch op_code{
        case 0x00: return 4
        case 0x06, 0x0E, 
             0x16, 0x1E, 
             0x26, 0x2E, 
             0x36, 0x3E:    set_r8(cpu, dest, fetch8(cpu))
                            return 12 if dest == 6 else 8

        case 0x18:          cpu.r.pc += u16(i8(fetch8(cpu)))
                            return 12
        case 0x20, 0x28, 
             0x30, 0x38:    offset:= u16(i8(fetch8(cpu)))
                            if check_cond(cpu, cc) {
                                cpu.r.pc += offset
                                return 12 
                            } else{
                                return 8
                            }

        case 0x01, 0x11,  
             0x21, 0x31:    set_r16(cpu, index16, fetch16(cpu))
                            return 12

        case 0xC2, 0xCA,
             0xD2, 0xDA:    target:= fetch16(cpu)
                            if check_cond(cpu, cc) {
                                cpu.r.pc = target
                                return 16 
                            } else{
                                return 12
                            }
        case 0xC3:          cpu.r.pc = fetch16(cpu)
                            return 16
        case 0x76:          cpu.halted = true
                            return 4
        
        case 0x40..=0x7F:   set_r8(cpu, dest, get_r8(cpu, source))
                            return 8 if (source == 6 || dest == 6) else 4

        case 0x80..=0x87:   alu_add(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4
        case 0x90..=0x97:   alu_sub(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4
        case 0xB8..=0xBF:   alu_cp(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4

        case 0xA0..=0xA7:   alu_and(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4  
        case 0xA8..=0xAF:   alu_xor(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4
        case 0xB0..=0xB7:   alu_or(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4    
        case 0x88..=0x8F:   alu_adc(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4
        case 0x98..=0x9F:   alu_sbc(cpu, get_r8(cpu, source))
                            return 8 if source == 6 else 4
                            
        case 0x04, 0x0C, 
             0x14, 0x1C,
             0x24, 0x2C,
             0x34, 0x3C:    inc:=alu_inc(cpu, get_r8(cpu, dest))
                            set_r8(cpu, dest, inc)
                            return 12 if dest == 6 else 4
        
        case 0x05, 0x0D, 0x15, 
             0x1D, 0x25, 
             0x2D, 0x35, 
             0x3D:          dec:=alu_dec(cpu, get_r8(cpu, dest))
                            set_r8(cpu, dest, dec)
                            return 12 if dest == 6 else 4

        case 0x03, 0x13,
             0x23, 0x33:    set_r16(cpu, index16, get_r16(cpu, index16)+1)
                            return 8

        case 0x0B, 0x1B,
             0x2B, 0x3B:    set_r16(cpu, index16, get_r16(cpu, index16)-1)
                            return 8
                        
        case 0x02, 0x12, 
             0x22, 0x32:    bus_write(cpu.bus, r16mem_addr(cpu, index16), cpu.r.a)
                            return 8

        case 0x0A, 0x1A, 
             0x2A, 0x3A:    cpu.r.a = bus_read(cpu.bus, r16mem_addr(cpu,index16))
                            return 8
        
        case 0xEA:          bus_write(cpu.bus, fetch16(cpu), cpu.r.a)
                            return 16

        case 0xFA:          cpu.r.a = bus_read(cpu.bus, fetch16(cpu))
                            return 16        
        
        case 0xE0:          bus_write(cpu.bus, 0xFF00 +  u16(fetch8(cpu)) , cpu.r.a)
                            return 12

        case 0xF0:          cpu.r.a = bus_read(cpu.bus, 0xFF00 +  u16(fetch8(cpu)))
                            return 12

        case 0xE2:          bus_write(cpu.bus, 0xFF00 +  u16(cpu.r.c) , cpu.r.a)
                            return 8

        case 0xF2:          cpu.r.a = bus_read(cpu.bus, 0xFF00 +  u16(cpu.r.c))
                            return 8
                            
        case 0xC5:          push16(cpu, get_bc(&cpu.r))
                            return 16
        case 0xD5:          push16(cpu, get_de(&cpu.r))
                            return 16
        case 0xE5:          push16(cpu, get_hl(&cpu.r))
                            return 16   
        case 0xF5:          push16(cpu, get_af(&cpu.r))
                            return 16

        case 0xC1:          set_bc(&cpu.r,pop16(cpu))
                            return 12
        case 0xD1:          set_de(&cpu.r,pop16(cpu))
                            return 12
        case 0xE1:          set_hl(&cpu.r,pop16(cpu))
                            return 12
        case 0xF1:          set_af(&cpu.r,pop16(cpu))
                            return 12

        case 0xCD:          target := fetch16(cpu)
                            push16(cpu, cpu.r.pc)
                            cpu.r.pc = target
                            return 24 
                            
        case 0xC9:          cpu.r.pc = pop16(cpu)
                            return 16     
                            
        case 0xC0, 0xC8, 
             0xD0, 0xD8:    if check_cond(cpu, cc){
                                cpu.r.pc = pop16(cpu)
                                return 20
                            }else{ 
                                return 8
                            }

        case 0xC4, 0xCC, 
             0xD4, 0xDC:    target := fetch16(cpu)
                            if check_cond(cpu, cc){
                                push16(cpu, cpu.r.pc)
                                cpu.r.pc = target
                                return 24
                            }else{ 
                                return 12
                            }

        case 0xC7, 0xCF, 
             0xD7, 0xDF, 
             0xE7, 0xEF, 
             0xF7, 0xFF:    push16(cpu, cpu.r.pc)
                            cpu.r.pc = u16(op_code & 0x38)
                            return 16

        case 0xC6:          alu_add(cpu, fetch8(cpu))
                            return 8
        case 0xCE:          alu_adc(cpu, fetch8(cpu))
                            return 8                    
        case 0xD6:          alu_sub(cpu, fetch8(cpu))
                            return 8
        case 0xDE:          alu_sbc(cpu, fetch8(cpu))
                            return 8
        case 0xE6:          alu_and(cpu, fetch8(cpu))
                            return 8
        case 0xEE:          alu_xor(cpu, fetch8(cpu))
                            return 8
        case 0xF6:          alu_or(cpu, fetch8(cpu))
                            return 8
        case 0xFE:          alu_cp(cpu, fetch8(cpu))
                            return 8
        case 0xE9:          cpu.r.pc = get_hl(&cpu.r)
                            return 4

        case 0x09, 0x19,
             0x29, 0x39:    alu_add16(cpu, get_r16(cpu, index16))
                            return 8

        case 0xF9:          cpu.r.sp =  get_hl(&cpu.r)  
                            return 8

        case 0x08:          bus_write16(cpu.bus, fetch16(cpu), cpu.r.sp)
                            return 20

        case 0xE8:          cpu.r.sp = sp_plus_e8(cpu)
                            return 16
        case 0xF8:          set_hl(&cpu.r, sp_plus_e8(cpu))
                            return 12

        case 0x2F:          cpu.r.a = ~cpu.r.a
                            cpu.r.f.n = true
                            cpu.r.f.h = true
                            return 4
        case 0x37:          cpu.r.f.n = false
                            cpu.r.f.h = false
                            cpu.r.f.c = true
                            return 4
        case 0x3F:          cpu.r.f.n = false
                            cpu.r.f.h = false
                            cpu.r.f.c = !cpu.r.f.c
                            return 4

        case 0x07:          rlca(cpu)
                            return 4
        case 0x0F:          rrca(cpu)
                            return 4
        case 0x17:          rla(cpu)
                            return 4
        case 0x1F:          rra(cpu)
                            return 4

        case 0xCB:          cb_op:= fetch8(cpu) 
                            return step_cb(cpu, cb_op)

        case 0xFB:          cpu.ime = true
                            return 4
        case 0xF3:          cpu.ime = false
                            return 4

        case 0xD9:          cpu.r.pc = pop16(cpu)
                            cpu.ime = true
                            return 16
        case 0x27:          daa(cpu)
                            return 4

        case:               fmt.panicf("unimplemented opcode %02X at %04X", op_code, pc)
    }
}

get_r8 :: proc(cpu: ^Cpu, idx: u8) -> u8{
    switch idx{
        case 0: return cpu.r.b
        case 1: return cpu.r.c
        case 2: return cpu.r.d
        case 3: return cpu.r.e
        case 4: return cpu.r.h
        case 5: return cpu.r.l
        case 6: return bus_read(cpu.bus, get_hl(&cpu.r))
        case 7: return cpu.r.a
        case: fmt.panicf("unknown index %02x", idx)
    }
}

set_r8 :: proc(cpu: ^Cpu, idx: u8, v: u8){
    switch idx{
        case 0: cpu.r.b = v
        case 1: cpu.r.c = v
        case 2: cpu.r.d = v
        case 3: cpu.r.e = v
        case 4: cpu.r.h = v
        case 5: cpu.r.l = v
        case 6: bus_write(cpu.bus, get_hl(&cpu.r), v)
        case 7: cpu.r.a = v
        case: fmt.panicf("unknown index %02x", idx)
    }
}

alu_add :: proc(cpu: ^Cpu, v: u8){
    sum16 := u16(v) + u16(cpu.r.a)
    sum := v + cpu.r.a
    nibble_sum := cpu.r.a & 0xF + v & 0xF
    cpu.r.f.c = true if sum16 > 0xFF else false
    cpu.r.f.h = true if nibble_sum > 0xF else false
    cpu.r.f.n = false
    cpu.r.f.z = true if sum ==0 else false
    cpu.r.a = sum
}

alu_cp ::proc(cpu: ^Cpu, v: u8){
    cpu.r.f.z = true if (cpu.r.a == v) else false
    cpu.r.f.n = true
    cpu.r.f.h = true if (cpu.r.a & 0xF < v & 0xF) else false
    cpu.r.f.c = true if (cpu.r.a < v) else false
}

alu_sub :: proc(cpu: ^Cpu, v: u8) {
    alu_cp(cpu, v)
    cpu.r.a -= v
}

alu_and :: proc(cpu: ^Cpu, v:u8){
    result := cpu.r.a & v
    cpu.r.f.z = true if (result == 0) else false
    cpu.r.f.n = false
    cpu.r.f.h = true
    cpu.r.f.c = false
    cpu.r.a = result
}
alu_xor :: proc(cpu: ^Cpu, v:u8){
    result := cpu.r.a ~ v
    cpu.r.f.z = true if (result == 0) else false
    cpu.r.f.n = false
    cpu.r.f.h = false
    cpu.r.f.c = false
    cpu.r.a = result
}
alu_or :: proc(cpu: ^Cpu, v:u8){
    result := cpu.r.a | v
    cpu.r.f.z = true if (result == 0) else false
    cpu.r.f.n = false
    cpu.r.f.h = false
    cpu.r.f.c = false
    cpu.r.a = result
}

alu_adc :: proc(cpu: ^Cpu, v: u8){
    carry := u8(cpu.r.f.c)
    sum16 := u16(v) + u16(cpu.r.a) + u16(carry)
    sum := v + cpu.r.a + carry
    nibble_sum := cpu.r.a & 0xF + v & 0xF + carry
    
    cpu.r.f.c = true if sum16 > 0xFF else false
    cpu.r.f.h = true if nibble_sum > 0xF else false
    cpu.r.f.n = false
    cpu.r.f.z = true if sum ==0 else false
    cpu.r.a = sum
}

alu_sbc :: proc(cpu: ^Cpu, v: u8) {
    carry := u8(cpu.r.f.c)
    sub := cpu.r.a - v - carry

    cpu.r.f.c = true if u16(cpu.r.a) < u16(v) + u16(carry) else false
    cpu.r.f.h = true if (cpu.r.a & 0xF) < (v & 0xF + carry) else false
    cpu.r.f.n = true
    cpu.r.f.z = true if u8(sub) == 0 else false
    cpu.r.a = u8(sub)

}

check_cond :: proc(cpu: ^Cpu, cc: u8) -> bool{
    switch cc{
        case 0: return !cpu.r.f.z
        case 1: return cpu.r.f.z
        case 2: return !cpu.r.f.c
        case 3: return cpu.r.f.c
        case: fmt.panicf("unknown cc %02x", cc)
    }
}

alu_inc :: proc(cpu: ^Cpu, v: u8) -> u8{
    val := v+1
    cpu.r.f.n = false
    cpu.r.f.z = true if val==0 else false
    cpu.r.f.h = true if val & 0xF == 0x0 else false

    return val
}

alu_dec :: proc(cpu: ^Cpu, v: u8) -> u8{
    val := v-1
    cpu.r.f.n = true
    cpu.r.f.z = true if val==0 else false
    cpu.r.f.h = true if val & 0xF == 0xF else false

    return val
}

get_r16 :: proc(cpu: ^Cpu, idx: u8) -> u16{
    switch idx{
        case 0: return get_bc(&cpu.r)
        case 1: return get_de(&cpu.r)
        case 2: return get_hl(&cpu.r)
        case 3: return cpu.r.sp
        case: fmt.panicf("unknown index %02x", idx)
    }
}

set_r16 :: proc(cpu: ^Cpu, idx: u8, v: u16){
    switch idx{
        case 0: set_bc(&cpu.r, v)
        case 1: set_de(&cpu.r, v)
        case 2: set_hl(&cpu.r, v)
        case 3: cpu.r.sp = v
        case: fmt.panicf("unknown index %02x", idx)
    }
}

r16mem_addr :: proc(cpu: ^Cpu, idx: u8) -> u16{
    switch idx{
        case 0: return get_bc(&cpu.r)
        case 1: return get_de(&cpu.r)
        case 2: hl := get_hl(&cpu.r)
                set_hl(&cpu.r, hl+1) // move +1
                return hl 
        case 3: hl := get_hl(&cpu.r)
                set_hl(&cpu.r, hl-1) // subtract 1
                return hl 
        case: fmt.panicf("unknown index %02x", idx)
    }
}

push16 :: proc(cpu: ^Cpu, v: u16){
    cpu.r.sp -= 0x2
    bus_write16(cpu.bus, cpu.r.sp, v)
}

pop16 :: proc(cpu: ^Cpu) -> u16{
    val := bus_read16(cpu.bus, cpu.r.sp)
    cpu.r.sp += 0x2
    return val
}

alu_add16 :: proc(cpu: ^Cpu, v: u16){
    hl_val := get_hl(&cpu.r)
    sum32 := u32(v) + u32(hl_val)
    sum := v + hl_val
    nibble_sum := hl_val & 0xFFF + v & 0xFFF
    cpu.r.f.c = true if sum32 > 0xFFFF else false
    cpu.r.f.h = true if nibble_sum > 0xFFF else false
    cpu.r.f.n = false
    set_hl(&cpu.r, sum)
}

sp_plus_e8 :: proc(cpu: ^Cpu) -> u16{
    e:=fetch8(cpu)
    offset := u16(i8(e))
    sp_lo:=u8(cpu.r.sp)
    cpu.r.f.c = true if u16(sp_lo) + u16(e) > 0xFF else false
    cpu.r.f.h = true if ((sp_lo & 0xF) + (e & 0xF)) > 0xF else false
    cpu.r.f.n = false
    cpu.r.f.z = false
    return cpu.r.sp + offset    
}


rlca :: proc(cpu: ^Cpu){
    cpu.r.a = rlc(cpu, cpu.r.a)
    cpu.r.f.z = false
}

rrca :: proc(cpu: ^Cpu){
    cpu.r.a = rrc(cpu, cpu.r.a)
    cpu.r.f.z = false
}

rla :: proc(cpu: ^Cpu){
    cpu.r.a = rl(cpu, cpu.r.a)
    cpu.r.f.z = false
}

rra :: proc(cpu: ^Cpu){
    cpu.r.a = rr(cpu, cpu.r.a)
    cpu.r.f.z = false
}

rlc :: proc(cpu: ^Cpu, v: u8) -> u8{
    bit7:= v >> 7
    new_v := (v << 1) | bit7 
    cpu.r.f.c = true if bit7 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false
    
    return new_v
}

rrc :: proc(cpu: ^Cpu, v: u8) -> u8{
    bit0:= v & 0x01   
    new_v := (v >> 1) | (bit0 << 7)
    cpu.r.f.c = true if bit0 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false

    return new_v
}

rl :: proc(cpu: ^Cpu, v: u8) -> u8{
    old_c := u8(cpu.r.f.c)
    bit7:= v >> 7
    new_v := (v << 1) | old_c
    cpu.r.f.c = true if bit7 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false

    return new_v
}

rr :: proc(cpu: ^Cpu, v: u8) -> u8{
    old_c := u8(cpu.r.f.c)
    bit0:= v & 0x01   
    new_v := (v >> 1) | (old_c << 7)
    cpu.r.f.c = true if bit0 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false
    
    return new_v
}

step_cb :: proc(cpu: ^Cpu, op: u8) -> int{
    idx := op&0x07
    reg := get_r8(cpu, idx)
    bit_num := (op >> 3) & 7

    switch op{
        case 0x00..=0x07:   set_r8(cpu, idx, rlc(cpu, reg))
        case 0x08..=0x0F:   set_r8(cpu, idx, rrc(cpu, reg))
        case 0x10..=0x17:   set_r8(cpu, idx, rl(cpu, reg))
        case 0x18..=0x1F:   set_r8(cpu, idx, rr(cpu, reg))
        case 0x20..=0x27:   set_r8(cpu, idx, sla(cpu, reg))
        case 0x28..=0x2F:   set_r8(cpu, idx, sra(cpu, reg))
        case 0x38..=0x3F:   set_r8(cpu, idx, srl(cpu, reg))
        case 0x30..=0x37:   set_r8(cpu, idx, swap(cpu, reg))
        case 0x40..=0x7F:   bit(cpu, reg, bit_num)
                            return 12 if idx == 6 else 8
        case 0x80..=0xBF:   set_r8(cpu, idx, res(reg, bit_num))
        case 0xC0..=0xFF:   set_r8(cpu, idx, set(reg, bit_num))
        case: fmt.panicf("unknown operation %02x", op)
    }
    return 16 if idx ==6 else 8
}

sla :: proc(cpu: ^Cpu, v: u8) -> u8{
    bit7:= v >> 7
    new_v := (v << 1) & 0xFF
    cpu.r.f.c = true if bit7 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false
    
    return new_v
}

srl :: proc(cpu: ^Cpu, v: u8) -> u8{
    old_c := u8(cpu.r.f.c)
    bit0:= v & 0x01   
    new_v := (v >> 1)
    cpu.r.f.c = true if bit0 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false
    
    return new_v

}

sra :: proc(cpu: ^Cpu, v: u8) -> u8{
    bit0:= v & 0x01   
    new_v := (v >> 1) | (v & 0x80)
    cpu.r.f.c = true if bit0 == 1 else false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false
    
    return new_v
}

swap :: proc(cpu: ^Cpu, v: u8) -> u8{
    new_v := v << 4 | v >> 4
    cpu.r.f.c = false
    cpu.r.f.z = true if new_v == 0 else false
    cpu.r.f.h = false
    cpu.r.f.n = false
    
    return new_v
}

bit :: proc(cpu: ^Cpu, v: u8, bit_num: u8){
    mask := u8(1) << bit_num
    cpu.r.f.z = true if v & mask == 0 else false
    cpu.r.f.h = true
    cpu.r.f.n = false
}

res :: proc(v: u8, bit_num: u8) -> u8{
    mask := u8(1) << bit_num
    return v & ~mask 
}

set :: proc(v: u8, bit_num: u8) -> u8{
    mask := u8(1) << bit_num
    return v | mask 
}

daa :: proc(cpu : ^Cpu){
    adj := u8(0)
    if cpu.r.f.n == false{
        if cpu.r.f.h ==true || (cpu.r.a &0x0F)> 9 {
            adj += 0x06}
        if cpu.r.f.c || cpu.r.a > 0x99 {
            adj += 0x60
            cpu.r.f.c = true
        }
        cpu.r.a += adj
    }else{
        if cpu.r.f.h == true {adj += 0x06}
        if cpu.r.f.c == true {adj += 0x60}
        cpu.r.a -= adj
    }
    cpu.r.f.z = true if cpu.r.a == 0 else false
    cpu.r.f.h = false
}

handle_interrupts :: proc(cpu: ^Cpu) -> int{
    pending := cpu.bus.ie & (cpu.bus.io[0x0F] & 0x1F)
    
    if pending != 0 { cpu.halted = false }
    
    if (pending != 0) && (cpu.ime == true) {

        cpu.ime = false
        push16(cpu, cpu.r.pc)
        for bit in u8(0)..<5 { 
            if pending & (1 << bit) != 0 {
                cpu.r.pc = u16(0x40 + bit * 8)
                cpu.bus.io[0x0F] &= ~(1 << bit)  
                return 20
            }
        }
    }
    return 0
}

    // pending = ie & if_reg & 0x1F     # asking AND wanted

    // if pending != 0 and ime
    //   bit = lowest set bit of pending  # bit 0 wins: VBlank goes first
    //   ime = false                      # no interrupts inside a handler
    //   if_reg &= ~(1 << bit)            # this request is handled
    //   push(pc)                         # the way back, like CALL
    //   pc = 0x40 + bit * 8              # like RST
    //   return 20                        # cycles, instead of running an instruction
    // end