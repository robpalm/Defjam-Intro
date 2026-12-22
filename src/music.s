
; Active score from the Defjam / RSI 1988 intro.
; Original player banner: Beathoven 1.09, Thomas Lopatic.
; Reconstructed from the intro's audio image, not original source.
;
; Call MusicInit once while Paula DMA is exclusively owned by the demo.
; Call MusicTick once per PAL VBlank, not on unrelated level-3 interrupts.
; Stop scheduling ticks before calling MusicStop. The caller owns/restores
; system interrupt, DMA master and ADKCON state. All three preserve registers.

MusicRegisterBase equ $dff0a0
MusicDmaCon       equ $dff096
MusicAudLocation  equ 0
MusicAudLen       equ 4
MusicAudPeriod    equ 6
MusicAudVolume    equ 8
MusicSetDma       equ $8000
MusicAllVoices    equ $000f

; Voice state follows the original 52-byte ABI.
VoiceAudRegs      equ 0
VoiceOrder        equ 4
VoiceOrderLoop    equ 8
VoiceDmaBit       equ 12
VoiceFlags        equ 14
VoiceFrames       equ 16
VoiceEvent        equ 18
VoiceTranspose    equ 22
VoiceTargetPeriod equ 24
VoicePitchPeriod  equ 26
VoiceGlideStep    equ 28
VoiceAttackWords  equ 30
VoiceSample       equ 32
VoiceLoopStart    equ 36
VoiceLoopEnd      equ 38
VoiceSampleBytes  equ 40
VoiceArpCount     equ 42
VoiceArpTable     equ 44
VoiceArpIndex     equ 48
VoiceSize         equ 52

VoiceFlagGlide    equ 0
VoiceFlagHold     equ 1
VoiceFlagOneShot  equ 2
VoiceFlagRelease  equ 3
VoiceFlagArp      equ 4

; Order entry: pattern pointer, reserved word, transpose.
PatternEnd        equ 0
EventInstrument   equ $80
EventGlide        equ $81
EventHold         equ $82
EventRelease      equ $83
EventArp          equ $84
InstrumentVolume  equ 0
InstrumentBytes   equ 2
InstrumentLoopIn  equ 4
InstrumentLoopOut equ 6
InstrumentSample  equ 8
InstrumentOneShot equ 12

        section defjamMusicCode,code

MusicInit:
        movem.l d0-d3/a0-a3,-(sp)
        move.w  #MusicAllVoices,MusicDmaCon
        lea     MusicVoices,a0
        moveq   #(4*VoiceSize/4)-1,d0
.Clear:
        clr.l   (a0)+
        dbf     d0,.Clear

        lea     MusicVoices,a0
        lea     MusicArrangement,a2
        lea     MusicRegisterBase,a3
        moveq   #3,d3
        moveq   #1,d2
.SetVoice:
        move.l  a3,VoiceAudRegs(a0)
        move.l  (a2)+,VoiceOrder(a0)
        move.l  (a2)+,VoiceOrderLoop(a0)
        move.w  d2,VoiceDmaBit(a0)
        move.w  #1,VoiceFrames(a0)
        move.w  #1,VoiceAttackWords(a0)
        move.l  #MusicSilence,VoiceSample(a0)
        move.w  #2,VoiceLoopEnd(a0)
        move.w  #2,VoiceSampleBytes(a0)
        clr.w   MusicAudVolume(a3)
        move.l  #MusicSilence,MusicAudLocation(a3)
        move.w  #1,MusicAudLen(a3)
        move.w  #$01ac,MusicAudPeriod(a3)
        movea.l VoiceOrder(a0),a1
        move.l  (a1),VoiceEvent(a0)
        move.w  6(a1),VoiceTranspose(a0)
        lea     VoiceSize(a0),a0
        lea     16(a3),a3
        add.w   d2,d2
        dbf     d3,.SetVoice
        ; Match the original init's initial DMA mask; AUD3 starts on its note.
        move.w  #$8007,MusicDmaCon
        movem.l (sp)+,d0-d3/a0-a3
        rts

MusicStop:
        move.w  #MusicAllVoices,MusicDmaCon
        clr.w   MusicRegisterBase+8
        clr.w   MusicRegisterBase+24
        clr.w   MusicRegisterBase+40
        clr.w   MusicRegisterBase+56
        rts

MusicTick:
        movem.l d0-d2/a0-a3,-(sp)
        lea     MusicVoices,a0
        bsr.w   MusicAdvanceVoice
        lea     VoiceSize(a0),a0
        bsr.w   MusicAdvanceVoice
        lea     VoiceSize(a0),a0
        bsr.w   MusicAdvanceVoice
        lea     VoiceSize(a0),a0
        bsr.w   MusicAdvanceVoice
        movem.l (sp)+,d0-d2/a0-a3
        rts

; Reload the loop/silent sample, then consume score events on the next row.
; Retain the original retrigger delay, measured in 68000 instruction cycles.
MusicAdvanceVoice:
        clr.b   d2
        move.b  VoiceFlags(a0),d0
        andi.b  #$0c,d0
        bne.s   MusicReloadSilence
        movea.l VoiceAudRegs(a0),a1
        move.w  VoiceLoopStart(a0),d0
        ext.l   d0
        add.l   VoiceSample(a0),d0
        move.l  d0,MusicAudLocation(a1)
        move.w  VoiceLoopEnd(a0),d1
        ext.l   d1
        add.l   VoiceSample(a0),d1
        sub.l   d0,d1
        lsr.l   #1,d1
        move.w  d1,MusicAudLen(a1)
        bra.s   MusicCountFrames
MusicReloadSilence:
        movea.l VoiceAudRegs(a0),a1
        move.l  #MusicSilence,MusicAudLocation(a1)
        move.w  #$0001,MusicAudLen(a1)
MusicCountFrames:
        subq.w  #1,VoiceFrames(a0)
        bne.w   MusicUpdatePitch
        move.b  VoiceFlags(a0),d0
        andi.b  #$03,d0
        nop     
MusicConsumeEvent:
        bclr    #VoiceFlagRelease,VoiceFlags(a0)
        movea.l VoiceEvent(a0),a1
        tst.w   (a1)
        bne.s   MusicEventFound
        addi.l  #$00000008,VoiceOrder(a0)
        movea.l VoiceOrder(a0),a1
        tst.l   (a1)
        beq.s   MusicLoopOrder
MusicStartNextOrder:
        move.l  (a1),VoiceEvent(a0)
        move.w  6(a1),VoiceTranspose(a0)
        bra.s   MusicConsumeEvent
MusicLoopOrder:
        movea.l VoiceOrderLoop(a0),a1
        move.l  a1,VoiceOrder(a0)
        bra.s   MusicStartNextOrder
MusicEventFound:
        move.w  (a1),d0
        cmpi.w  #EventRelease,d0
        beq.s   MusicCheckInstrument
        bclr    #VoiceFlagArp,VoiceFlags(a0)
        move.w  VoiceDmaBit(a0),MusicDmaCon
        move.b  #$ff,d2            ; arrange a DMA start after the attack gap
MusicCheckInstrument:
        cmpi.w  #EventInstrument,d0
        bne.s   MusicCheckGlide
        movea.l 2(a1),a2
        bset    #VoiceFlagOneShot,VoiceFlags(a0)
        tst.w   12(a2)
        bne.s   MusicUseFullSample
        bclr    #VoiceFlagOneShot,VoiceFlags(a0)
MusicUseFullSample:
        movea.l VoiceAudRegs(a0),a3
        move.w  InstrumentVolume(a2),MusicAudVolume(a3)
        btst    #VoiceFlagOneShot,VoiceFlags(a0)
        bne.s   MusicUseLoopAttack
        move.w  InstrumentLoopIn(a2),d0
        bra.s   MusicApplyAttack
MusicUseLoopAttack:
        move.w  InstrumentBytes(a2),d0
MusicApplyAttack:
        lsr.w   #1,d0
        move.w  d0,MusicAudLen(a3)
        move.w  d0,VoiceAttackWords(a0)
        move.l  InstrumentSample(a2),d0
        move.l  d0,MusicAudLocation(a3)
        move.l  d0,VoiceSample(a0)
        move.w  InstrumentLoopIn(a2),VoiceLoopStart(a0)
        move.w  InstrumentLoopOut(a2),VoiceLoopEnd(a0)
        move.w  InstrumentBytes(a2),VoiceSampleBytes(a0)
        addq.l  #6,VoiceEvent(a0)
        bra.w   MusicConsumeEvent
MusicCheckGlide:
        cmpi.w  #EventGlide,d0
        bne.s   MusicCheckHold
        move.w  2(a1),VoiceGlideStep(a0)
        beq.s   MusicDisableGlide
        bset    #VoiceFlagGlide,VoiceFlags(a0)
        move.w  VoiceDmaBit(a0),d0
        ori.w   #MusicSetDma,d0
        move.w  d0,MusicDmaCon
        bra.s   MusicSkipParameterEvent
MusicDisableGlide:
        bclr    #VoiceFlagGlide,VoiceFlags(a0)
MusicSkipParameterEvent:
        addq.l  #4,VoiceEvent(a0)
        bra.w   MusicConsumeEvent
MusicCheckHold:
        cmpi.w  #EventHold,d0
        bne.s   MusicCheckRelease
        tst.w   2(a1)
        beq.s   MusicDisableHold
        bset    #VoiceFlagHold,VoiceFlags(a0)
        move.w  VoiceDmaBit(a0),d0
        ori.w   #MusicSetDma,d0
        move.w  d0,MusicDmaCon
        bra.s   MusicSkipHoldEvent
MusicDisableHold:
        bclr    #VoiceFlagHold,VoiceFlags(a0)
MusicSkipHoldEvent:
        addq.l  #4,VoiceEvent(a0)
        bra.w   MusicConsumeEvent
MusicCheckRelease:
        cmpi.w  #EventRelease,d0
        bne.s   MusicCheckArpeggio
        bset    #VoiceFlagRelease,VoiceFlags(a0)
        btst    #VoiceFlagOneShot,VoiceFlags(a0)
        bne.s   MusicApplyReleaseTime
        move.w  VoiceDmaBit(a0),MusicDmaCon
        move.b  #$ff,d2            ; arrange a DMA start after the attack gap
        movea.l VoiceAudRegs(a0),a2
        move.w  VoiceLoopEnd(a0),d0
        ext.l   d0
        add.l   VoiceSample(a0),d0
        move.l  d0,MusicAudLocation(a2)
        move.w  VoiceSampleBytes(a0),d0
        sub.w   VoiceLoopEnd(a0),d0
        lsr.w   #1,d0
        move.w  d0,MusicAudLen(a2)
MusicApplyReleaseTime:
        move.w  2(a1),d0
        mulu    #$0003,d0
        move.w  d0,VoiceFrames(a0)
        addq.l  #4,VoiceEvent(a0)
        bra.w   MusicUpdatePitch
MusicCheckArpeggio:
        cmpi.w  #EventArp,d0
        bne.s   MusicReadNote
        bset    #VoiceFlagArp,VoiceFlags(a0)
        move.w  2(a1),d0
        mulu    #$0003,d0
        move.w  d0,VoiceFrames(a0)
        move.w  4(a1),VoiceArpCount(a0)
        lea     6(a1),a2
        move.l  a2,VoiceArpTable(a0)
        clr.w   VoiceArpIndex(a0)
        move.w  VoiceArpCount(a0),d0
        lsl.w   #1,d0
        addi.w  #$0006,d0
        ext.l   d0
        add.l   d0,VoiceEvent(a0)
        bra.s   MusicApplyNoteSample
MusicReadNote:
        subq.w  #1,d0
        add.w   VoiceTranspose(a0),d0
        addi.w  #$0003,d0
        lsl.w   #1,d0
        lea     MusicPeriodTable,a2
        move.w  0(a2,d0.W),VoiceTargetPeriod(a0)
        move.w  2(a1),d0
        mulu    #$0003,d0
        move.w  d0,VoiceFrames(a0)
        addq.l  #4,VoiceEvent(a0)
MusicApplyNoteSample:
        move.b  VoiceFlags(a0),d0
        andi.b  #$03,d0
        bne.s   MusicUpdatePitch
        movea.l VoiceAudRegs(a0),a2
        move.l  VoiceSample(a0),MusicAudLocation(a2)
        move.w  VoiceAttackWords(a0),MusicAudLen(a2)
MusicUpdatePitch:
        btst    #VoiceFlagArp,VoiceFlags(a0)
        beq.s   MusicUpdateGlide
        move.w  VoiceArpIndex(a0),d0
        ext.l   d0
        lsl.l   #1,d0
        movea.l VoiceArpTable(a0),a2
        move.w  0(a2,d0.L),d0
        subq.w  #1,d0
        add.w   VoiceTranspose(a0),d0
        addi.w  #$0003,d0
        lsl.w   #1,d0
        lea     MusicPeriodTable,a2
        move.w  0(a2,d0.W),VoiceTargetPeriod(a0)
        move.w  VoiceArpIndex(a0),d0
        addq.w  #1,d0
        cmp.w   VoiceArpCount(a0),d0
        bne.s   MusicStoreArpPosition
        clr.w   d0
MusicStoreArpPosition:
        move.w  d0,VoiceArpIndex(a0)
        bra.s   MusicSetArpPeriod
MusicUpdateGlide:
        btst    #VoiceFlagGlide,VoiceFlags(a0)
        beq.s   MusicSetArpPeriod
        move.w  VoicePitchPeriod(a0),d0
        cmp.w   VoiceTargetPeriod(a0),d0
        beq.s   MusicWritePeriod
        bhi.s   MusicGlideDown
        add.w   VoiceGlideStep(a0),d0
        cmp.w   VoiceTargetPeriod(a0),d0
        bcs.s   MusicSetGlidePeriod
MusicClampPeriod:
        move.w  VoiceTargetPeriod(a0),d0
        bra.s   MusicSetGlidePeriod
MusicGlideDown:
        sub.w   VoiceGlideStep(a0),d0
        cmp.w   VoiceTargetPeriod(a0),d0
        bcs.s   MusicClampPeriod
MusicSetGlidePeriod:
        move.w  d0,VoicePitchPeriod(a0)
        bra.s   MusicWritePeriod
MusicSetArpPeriod:
        move.w  VoiceTargetPeriod(a0),d0
        move.w  d0,VoicePitchPeriod(a0)
MusicWritePeriod:
        movea.l VoiceAudRegs(a0),a2
        move.w  VoicePitchPeriod(a0),MusicAudPeriod(a2)
        tst.b   d2
        bne.s   MusicWaitForDma
        move.b  VoiceFlags(a0),d0
        andi.b  #$03,d0
        bne.s   MusicVoiceDone
MusicWaitForDma:
        move.w  #$00c0,d0
MusicDmaDelay:
        nop     
        dbf     d0,MusicDmaDelay
        move.w  VoiceDmaBit(a0),d0
        ori.w   #MusicSetDma,d0
        move.w  d0,MusicDmaCon
MusicVoiceDone:
        rts     

        section defjamMusicData,data

; Original period table, 27 words. Events use note + order transpose + 2.
MusicPeriodTable:
        dc.w    $021a,$01fc,$01e0,$01c5,$01ac,$0194,$017d,$0168
        dc.w    $0153,$0140,$012e,$011d,$010d,$00fe,$00f0,$00e2
        dc.w    $00d6,$00ca,$00be,$00b4,$00aa,$00a0,$0097,$008f
        dc.w    $0087,$007f,$0078

MusicArrangement:
        dc.l    DrumOrders,DrumOrders
        dc.l    LeadOrders,LeadLoop
        dc.l    HarmonyOrders,HarmonyLoop
        dc.l    BassOrders,BassLoop

; One long pointer, reserved word and semitone transpose per order.
DrumOrders:
        dc.l    DrumPhrase
        dc.w    0,0
        dc.l    0               ; wrap to this channel loop order

LeadOrders:
        dc.l    LeadPickup
        dc.w    0,0
LeadLoop:
        dc.l    LeadPhrase
        dc.w    0,0
        dc.l    0               ; wrap to this channel loop order

HarmonyOrders:
        dc.l    HarmonyPickup
        dc.w    0,0
HarmonyLoop:
        dc.l    HarmonyPhrase
        dc.w    0,0
        dc.l    0               ; wrap to this channel loop order

BassOrders:
        dc.l    BassPhrase
        dc.w    0,0
        dc.l    BassPhrase
        dc.w    0,0
BassLoop:
        dc.l    BassPhrase
        dc.w    0,0
        dc.l    BassPhrase
        dc.w    0,8
        dc.l    BassPhrase
        dc.w    0,10
        dc.l    BassPhrase
        dc.w    0,3
        dc.l    BassPhrase
        dc.w    0,5
        dc.l    BassPhrase
        dc.w    0,6
        dc.l    BassPhrase
        dc.w    0,7
        dc.l    BassPhrase
        dc.w    0,7
        dc.l    BassPhrase
        dc.w    0,0
        dc.l    BassPhrase
        dc.w    0,8
        dc.l    BassPhrase
        dc.w    0,10
        dc.l    BassPhrase
        dc.w    0,3
        dc.l    BassPhrase
        dc.w    0,5
        dc.l    BassVariation
        dc.w    0,6
        dc.l    BassPhrase
        dc.w    0,0
        dc.l    BassPhrase
        dc.w    0,0
        dc.l    0               ; wrap to this channel loop order

; Score command lengths are echoed by the player. Durations are in 3-frame units.
DrumPhrase:
        dc.w    EventInstrument
        dc.l    FirstDrumInstrument
        dc.w    17,8
        dc.w    EventInstrument
        dc.l    ShortDrumInstrument
        dc.w    17,8
        dc.w    EventInstrument
        dc.l    SecondDrumInstrument
        dc.w    17,8
        dc.w    EventInstrument
        dc.l    ShortDrumInstrument
        dc.w    17,8
        dc.w    PatternEnd

LeadPickup:
        dc.w    EventInstrument
        dc.l    SilentInstrument
        dc.w    1,48
        dc.w    PatternEnd

LeadPhrase:
        dc.w    EventInstrument
        dc.l    LeadInstrument
        dc.w    1,4
        dc.w    3,4
        dc.w    4,4
        dc.w    6,4
        dc.w    8,24
        dc.w    1,8
        dc.w    13,32
        dc.w    11,16
        dc.w    6,16
        dc.w    8,32
        dc.w    9,24
        dc.w    8,8
        dc.w    7,16
        dc.w    3,16
        dc.w    8,48
        dc.w    1,4
        dc.w    3,4
        dc.w    4,4
        dc.w    6,4
        dc.w    8,24
        dc.w    1,8
        dc.w    13,32
        dc.w    11,16
        dc.w    6,16
        dc.w    8,32
        dc.w    9,24
        dc.w    8,4
        dc.w    6,4
        dc.w    4,16
        dc.w    3,8
        dc.w    8,8
        dc.w    1,48
        dc.w    PatternEnd

HarmonyPickup:
        dc.w    EventInstrument
        dc.l    SilentInstrument
        dc.w    1,64
        dc.w    PatternEnd

HarmonyPhrase:
        dc.w    EventInstrument
        dc.l    HarmonyInstrument
        dc.w    EventArp,32,3,8,13,16
        dc.w    EventArp,32,3,9,13,16
        dc.w    EventArp,32,3,6,11,15
        dc.w    EventArp,32,3,8,11,16
        dc.w    EventArp,32,3,9,13,18
        dc.w    EventArp,32,3,7,10,15
        dc.w    EventArp,32,3,8,13,15
        dc.w    EventArp,32,3,8,12,15
        dc.w    EventArp,32,3,8,13,16
        dc.w    EventArp,32,3,9,13,16
        dc.w    EventArp,32,3,6,11,15
        dc.w    EventArp,32,3,8,11,16
        dc.w    EventArp,32,3,9,13,18
        dc.w    EventArp,16,3,7,10,15
        dc.w    EventArp,16,3,8,12,15
        dc.w    EventArp,64,3,8,13,16
        dc.w    PatternEnd

BassPhrase:
        dc.w    EventInstrument
        dc.l    BassInstrument
        dc.w    1,16
        dc.w    13,8
        dc.w    1,8
        dc.w    PatternEnd

BassVariation:
        dc.w    EventInstrument
        dc.l    BassInstrument
        dc.w    1,16
        dc.w    14,8
        dc.w    2,8
        dc.w    PatternEnd

; Volume, sample size, loop start/end, sample pointer and one-shot flag.
SilentInstrument:
        dc.w    0,2,0,0
        dc.l    MusicSilence
        dc.w    1
LeadInstrument:
        dc.w    40,8192,3920,4416
        dc.l    MelodySample
        dc.w    0
HarmonyInstrument:
        dc.w    24,8192,3920,4416
        dc.l    MelodySample
        dc.w    0
BassInstrument:
        dc.w    62,6552,0,0
        dc.l    BassSample
        dc.w    1
ShortDrumInstrument:
        dc.w    48,1696,0,0
        dc.l    ShortDrumSample
        dc.w    1
FirstDrumInstrument:
        dc.w    64,4006,0,0
        dc.l    FirstDrumSample
        dc.w    1
SecondDrumInstrument:
        dc.w    64,4006,0,0
        dc.l    SecondDrumSample
        dc.w    1

        section defjamMusicBss,bss
MusicVoices:
        ds.b    4*VoiceSize

        section defjamMusicChip,data_c
MusicSilence:
        dc.w    0
MelodySample:
        incbin  "assets/music/looped-melody.s8"
BassSample:
        incbin  "assets/music/bass.s8"
ShortDrumSample:
        incbin  "assets/music/drum-short.s8"
FirstDrumSample:
        incbin  "assets/music/drum-first.s8"
SecondDrumSample:
        incbin  "assets/music/drum-second.s8"
