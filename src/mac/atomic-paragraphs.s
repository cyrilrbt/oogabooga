// Collapse interior out-of-flow separators while preserving shared enclosing
// block boundaries. Keep UTF-16 indices stable and retain original child strings
// for shaping, selection and accessibility.
// attributed parent storage, atomic record, document, UTF-16 layout/map.
.include "src/mac/mac.inc"
.include "src/mac/atomic.inc"
.include "src/engine/css.inc"
.include "src/engine/engine.inc"
.text
.globl _mac_atomic_flatten_parent
_mac_atomic_flatten_parent:
    ENTER
    mov x19, x0
    mov x20, x1
    add x9, x20, #AT_META
    ldr x9, [x9, #(1840+(CSS_POSITION-48)*8)]
    cmp x9, #2
    b.lo Lat_flat_done
    // A trailing separator can also close an enclosing in-flow block. Keep
    // that boundary outside the atomic slot so TextKit lays out the next block
    // independently. Document/body separators remain collapsible.
    str xzr, [sp, #144]
    ldr x9, [x20, #AT_NODE]
    ldr x10, [x2, #16]
    mov x11, #40
    madd x9, x9, x11, x10
    ldr x14, [x9, #24]
    ldr x9, [x9, #8]
    ldr x12, [x2, #72]
    ldr x13, [x3, #16]
    ldr x14, [x13, x14, lsl #3]
    mov x16, #ENGINE_MAX_DEPTH
Lat_flat_parent:
    cbz x16, Lat_flat_parent_done
    sub x16, x16, #1
    tbnz x9, #63, Lat_flat_parent_done
    madd x17, x9, x11, x10
    ldr x15, [x17]
    cmp x15, #NODE_HTML
    b.eq Lat_flat_parent_done
    cmp x15, #NODE_BODY
    b.eq Lat_flat_parent_done
    cbz x9, Lat_flat_parent_done
    add x15, x12, x9, lsl #11
    ldr x15, [x15, #88]
    cmp x15, #2
    b.eq Lat_flat_parent_next
    cmp x15, #5
    b.eq Lat_flat_parent_next
    ldr x15, [x17, #24]
    ldr x15, [x13, x15, lsl #3]
    cmp x15, x14
    cset x15, eq
    str x15, [sp, #144]
    b Lat_flat_parent_done
Lat_flat_parent_next:
    ldr x9, [x17, #8]
    b Lat_flat_parent
Lat_flat_parent_done:
    ADDR x0, atomic_mutable_string
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    bl _objc_msgSend
    mov x21, x0
    CLASS NSString
    ADDR x2, atomic_zero_space
    MSG stringUTF8
    mov x22, x0
    ldp x23, x24, [x20, #AT_START]
    add x24, x24, x23
Lat_flat_next:
    cmp x23, x24
    b.hs Lat_flat_done
    mov x0, x21
    mov x2, x23
    MSG characterAtIndex
    cmp x0, #10
    b.eq Lat_flat_replace
    cmp x0, #13
    b.ne Lat_flat_advance
Lat_flat_replace:
    add x9, x23, #1
    cmp x9, x24
    b.ne Lat_flat_collapse
    ldr x9, [sp, #144]
    cbz x9, Lat_flat_collapse
    // The terminating native paragraph belongs to the enclosing block, not
    // the out-of-flow glyph slot. Do not null its native separator glyph.
    ldr x9, [x20, #AT_LENGTH]
    sub x9, x9, #1
    str x9, [x20, #AT_LENGTH]
    b Lat_flat_advance
Lat_flat_collapse:
    ADDR x0, atomic_replace_range
    bl _sel_registerName
    mov x1, x0
    mov x0, x21
    mov x2, x23
    mov x3, #1
    mov x4, x22
    bl _objc_msgSend
Lat_flat_advance:
    add x23, x23, #1
    b Lat_flat_next
Lat_flat_done:
    LEAVE
.section __TEXT,__cstring,cstring_literals
atomic_mutable_string: .asciz "mutableString"
atomic_replace_range: .asciz "replaceCharactersInRange:withString:"
atomic_zero_space: .asciz "\342\200\213"
