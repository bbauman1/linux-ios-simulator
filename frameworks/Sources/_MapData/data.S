.section .rodata
.globl tapsim_world, tapsim_world_end, tapsim_places, tapsim_places_end
.hidden tapsim_world, tapsim_world_end, tapsim_places, tapsim_places_end
.balign 16
tapsim_world: .incbin "world.bin"
tapsim_world_end:
.balign 16
tapsim_places: .incbin "places.bin"
tapsim_places_end:
.section .note.GNU-stack,"",@progbits
