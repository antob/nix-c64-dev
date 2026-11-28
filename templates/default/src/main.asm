// Entry point. Build with `just build`, run with `just run`.

BasicUpstart2(start)

start:
    sei
    lda #$7f
    sta $dc0d               // CIA1 interrupts off
    lda $dc0d
    lda #<irq
    sta $0314
    lda #>irq
    sta $0315
    lda #$1b
    sta $d011
    lda #$80
    sta $d012               // raster line for the interrupt
    lda #$01
    sta $d01a               // enable raster interrupt
    cli
    jmp *

irq:
    inc $d019               // acknowledge
    inc $d020
    jmp $ea31
