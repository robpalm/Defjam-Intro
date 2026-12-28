
                     include    "src/hardware.i"
                     section    DefjamCode,code
                     xdef       Start,DemoLoop,DemoVBlank

RasterProfile   equ 0                                                                  ; 1=raster workload bars, 0=normal demo

StarCount       equ 60                                                                 ; try 60, 80 or 96 (multiple of four)

Start:
                     movem.l    d2-d7/a2-a6,-(sp)
                     movea.l    4.w,a6
                     lea        GraphicsName(pc),a1
                     moveq      #0,d0
                     jsr        OpenLibrary(a6)
                     move.l     d0,GraphicsBase
                     beq.w      NoGraphics
                     bsr.w      ReservePaula
                     tst.l      d0
                     bne.w      CloseOnBusy
                     movea.l    GraphicsBase,a6
                     jsr        OwnBlitter(a6)
                     jsr        WaitBlit(a6)
                     movea.l    4.w,a6
                     jsr        Forbid(a6)
                     move.w     DMACONR,d0
                     andi.w     #$07ff,d0
                     move.w     d0,SavedDMA
                     andi.w     #$000f,d0
                     bne.w      AudioBusy

                     movea.l    GraphicsBase,a6
                     move.l     GfxView(a6),SavedView
                     move.l     GfxLOF(a6),SavedLOF
                     suba.l     a1,a1
                     jsr        LoadView(a6)
                     jsr        WaitTOF(a6)
                     jsr        WaitTOF(a6)
                     move.w     DMACONR,d0
                     andi.w     #$000f,d0
                     bne.w      RevertView

        ; Only the demo's display and Blitter own DMA during initialization.
                     move.w     #$05af,DMACON
                     move.w     #$8640,DMACON
                     bsr.w      PrepareEffects
                     move.w     #300,d7
.prelude:
                     jsr        AdvanceFineScroll
                     jsr        DrawStars
                     jsr        AdvanceStars
                     eori.w     #$00ff,d7
                     move.w     d7,COLOR00
                     move.w     d7,BPLCON1
                     eori.w     #$00ff,d7
                     move.w     d7,COLOR01
                     dbf        d7,.prelude
                     bsr.w      ClearStars
                     jsr        WaitBlitter
                     move.l     #StarBack0,StarDrawBuffer
                     movea.l    GraphicsBase,a6
                     lea        CopperProgram,a0
                     move.l     a0,GfxLOF(a6)
                     move.l     a0,COP1LC
                     clr.w      COPJMP1
                     move.w     #$8380,DMACON
                     bsr.w      TakePaulaRegisters
                     jsr        MusicInit
                     movea.l    4.w,a6
                     lea        DemoInterrupt,a1
                     moveq      #5,d0
                     jsr        AddIntServer(a6)

DemoLoop:
                     ifne       RasterProfile
                     move.w     #$0500,COLOR00                                         ; red: scroll/logo/star work in first half
                     endif
                     jsr        ShiftScrollBitmap
                     jsr        WaitBlitter
                     move.l     #$ffffffff,BLTAFWM
                     clr.w      BLTCON1
                     move.w     #38,BLTCMOD
                     move.w     #38,BLTBMOD
                     clr.w      BLTAMOD
                     move.w     #38,BLTDMOD
                     jsr        ShiftLogoRows
                     jsr        DelayLogoWave
                     bsr.w      RenderStarFrame
                     ifne       RasterProfile
                     jsr        WaitBlitter                                            ; include any pending DMA work
                     clr.w      COLOR00                                                ; black: idle until raster 255
                     endif
                     jsr        WaitRaster255
                     ifne       RasterProfile
                     move.w     #$0006,COLOR00                                         ; blue: second half's work
                     endif
                     bsr.w      PresentStars
                     jsr        ShiftScrollBitmap
                     jsr        AdvanceFineScroll
                     bsr.w      RenderStarFrame
                     ifne       RasterProfile
                     jsr        WaitBlitter                                            ; include any pending DMA work
                     clr.w      COLOR00                                                ; black: idle until raster 255
                     endif
                     jsr        WaitRaster255
                     bsr.w      PresentStars
                     btst       #6,MousePort
                     bne.w      DemoLoop

        ; Stop our IRQ callback and DMA before returning the display to DOS.
                     movea.l    4.w,a6
                     lea        DemoInterrupt,a1
                     moveq      #5,d0
                     jsr        RemIntServer(a6)
                     jsr        MusicStop
                     jsr        WaitBlitter
                     move.w     #$05af,DMACON
                     bsr.w      RestorePaulaRegisters
                     movea.l    GraphicsBase,a6
                     move.l     SavedLOF,GfxLOF(a6)
                     move.l     SavedView,a1
                     jsr        LoadView(a6)
                     move.l     GfxCopInit(a6),COP1LC
                     clr.w      COPJMP1
                     move.w     #$07ff,DMACON
                     move.w     SavedDMA,d0
                     ori.w      #$8000,d0
                     move.w     d0,DMACON
                     movea.l    4.w,a6
                     jsr        Permit(a6)
                     movea.l    GraphicsBase,a6
                     jsr        WaitTOF(a6)
                     jsr        WaitTOF(a6)
                     jsr        DisownBlitter(a6)
                     moveq      #0,d7
                     bra.s      CloseAndRelease
RevertView:
                     move.l     SavedView,a1
                     jsr        LoadView(a6)
AudioBusy:
                     movea.l    4.w,a6
                     jsr        Permit(a6)
                     movea.l    GraphicsBase,a6
                     jsr        DisownBlitter(a6)
                     moveq      #20,d7
CloseAndRelease:
                     bsr.w      ReleasePaula
                     bra.s      CloseGraphics
CloseOnBusy:
                     moveq      #20,d7
CloseGraphics:
                     movea.l    4.w,a6
                     movea.l    GraphicsBase,a1
                     jsr        CloseLibrary(a6)
                     move.l     d7,d0
                     bra.s      ReturnToDOS
NoGraphics:
                     moveq      #20,d0
ReturnToDOS:
                     movem.l    (sp)+,d2-d7/a2-a6
                     rts

DemoVBlank:
                     jsr        MusicTick
                     moveq      #0,d0
                     rts
GraphicsName:
                     dc.b       "graphics.library",0
MusicServerName:
                     dc.b       "Defjam Beathoven replay",0
                     even

; Draw into the hidden pair while the Copper displays the other pair.
; CPU projection overlaps the Blitter clear; no display tearing from stars.
RenderStarFrame:
                     bsr.w      ClearStars
                     jsr        StepStarfield
                     jsr        WaitBlitter
                     jmp        DrawStars

; At raster 255 (after the visible area), publish both bitplane pointers.
PresentStars:
                     move.l     StarDrawBuffer,d1
                     lea        CopperProgram+20,a0
                     move.l     d1,d0
                     bsr.w      CopperPointer
                     lea        CopperProgram+28,a0
                     move.l     d1,d0
                     addi.l     #8000,d0
                     bsr.w      CopperPointer
                     cmpi.l     #StarPlane0,d1
                     beq.s      .useBack
                     move.l     #StarPlane0,StarDrawBuffer
                     rts
.useBack:
                     move.l     #StarBack0,StarDrawBuffer
                     rts

ClearStars:
                     jsr        WaitBlitter
        ; KS1.2 may leave DESC set after disk I/O. Clear it explicitly.
                     clr.w      BLTCON1
                     clr.l      BLTAMOD
                     move.w     #$0100,BLTCON0
                     move.l     StarDrawBuffer,BLTDPTH
                     move.w     #$6414,BLTSIZE
                     rts

PrepareEffects:
                     lea        GraphicsDMA,a0
                     move.w     #(GraphicsDMAEnd-GraphicsDMA)/4-1,d0
.clear:
                     clr.l      (a0)+
                     dbf        d0,.clear
                     lea        StarWork,a0
                     move.w     #(StarWorkEnd-StarWork)/4-1,d0
.clearStars:
                     clr.l      (a0)+
                     dbf        d0,.clearStars
                     clr.w      EffectFlags
                     clr.w      ScrollStepCounter
                     move.l     #ScrollText,ScrollTextCursor
                     move.l     #WaveSteps,WaveTableCursor
                     move.l     #FineScrollWave,FineScrollCursor
                     move.l     #StarModes,StarModeCursor
                     move.l     #StarSeedX,SeedXCursor
                     move.l     #StarSeedY,SeedYCursor
                     move.l     #StarPlane0,StarDrawBuffer

                     lea        LogoAsset,a0
                     lea        LogoPlane,a1
                     move.w     #(LogoAssetEnd-LogoAsset)/4-1,d0
.logo:
                     move.l     (a0)+,(a1)+
                     dbf        d0,.logo
                     lea        WaveMasks,a0
                     moveq      #3,d0
                     move.l     #$0000f000,d2
.maskRow:
                     moveq      #99,d1
.maskWord:
                     move.w     d2,(a0)+
                     dbf        d1,.maskWord
                     asr.l      #4,d2
                     dbf        d0,.maskRow

                     lea        CopperHeadTemplate,a1
                     lea        CopperProgram,a0
                     moveq      #CopperHeadSize/4-1,d0
.copyHead:
                     move.l     (a1)+,(a0)+
                     dbf        d0,.copyHead
                     jsr        PaintCopperGradient
                     jsr        BuildRasterRows

                     ifne       RasterProfile
        ; Keep the Copper from overwriting the CPU timing colour.
        ; COLOR31 is not displayed by this three-bitplane, sprite-free demo.
        ; Walk the existing list without changing its length or wait positions.
                     lea        CopperProgram,a0
.profileCopper:
                     cmpi.l     #$fffffffe,(a0)
                     beq.s      .profileDone
                     cmpi.w     #$0180,(a0)
                     bne.s      .profileNext
                     move.w     #$01be,(a0)
.profileNext:
                     addq.l     #4,a0
                     bra.s      .profileCopper
.profileDone:
                     endif

        ; Patch both words of all DMA pointers, not just the old bank number.
                     lea        CopperProgram+12,a0
                     move.l     #LogoPlane+$020a,d0
                     bsr.s      CopperPointer
                     lea        CopperProgram+20,a0
                     move.l     #StarPlane0,d0
                     bsr.s      CopperPointer
                     lea        CopperProgram+28,a0
                     move.l     #StarPlane1,d0
                     bsr.s      CopperPointer
                     lea        CopperProgram+100,a0
                     move.l     #ScrollPlane,d0
                     bsr.s      CopperPointer
                     lea        CopperProgram+164,a0
                     move.l     #LogoPlane+$0322,d0
                     bsr.s      CopperPointer
                     movea.l    CopperRows,a0
                     lea        600+24(a0),a0
                     move.l     #ScrollPlane,d0
                     bsr.s      CopperPointer
                     jsr        SeedStarfield
                     rts
CopperPointer:
                     move.w     d0,6(a0)
                     swap       d0
                     move.w     d0,2(a0)
                     rts

                     include    "src/effects.s"
                     include    "src/audio-device.s"

                     section    DefjamData,data
DemoInterrupt:
                     dc.l       0,0
                     dc.b       2,10
                     dc.l       MusicServerName,0,DemoVBlank
                     include    "src/tables.s"

; R(z) = round(3000*2048/z). Q11.5 coordinate * R, divided by 65536,
; gives the rounded pixel projection: x*3000/(32*z).
; One word per possible depth, generated by VASM; no runtime math library.
                     even
StarReciprocal:
StarReciprocalDepth  SET        0
                     rept       14001
                     iflt       StarReciprocalDepth-192
                     dc.w       0
                     else
                     dc.w       (6144000+StarReciprocalDepth/2)/StarReciprocalDepth
                     endif
StarReciprocalDepth  SET        StarReciprocalDepth+1
                     endr

LogoAsset:
                     incbin     "assets/display/defjam-logo.planes"
LogoAssetEnd:
ScrollFont:
                     incbin     "assets/display/scroll-font.planes"
ScrollText:
                     incbin     "assets/display/scrolltext.txt"
                     dc.b       $ff
                     even

                     section    DefjamState,bss
GraphicsBase:        ds.l       1
SavedView:           ds.l       1
SavedLOF:            ds.l       1
SavedDMA:            ds.w       1
SavedPaulaIRQ:       ds.w       1
SavedModulation:     ds.w       1
AudioPort:           ds.b       34
AudioIO:             ds.b       68
EffectFlags:         ds.w       1
WaveTableCursor:     ds.l       1
FineScrollCursor:    ds.l       1
CopperRows:          ds.l       1
StarModeCursor:      ds.l       1
SeedXCursor:         ds.l       1
SeedYCursor:         ds.l       1
ScrollTextCursor:    ds.l       1
ScrollStepCounter:   ds.w       1
StarDrawBuffer:      ds.l       1
                     cnop       0,4
StarWork:
StarState:           ds.b       StarCount*6
ProjectedStars:      ds.b       StarCount*4
StarDepthStep:       ds.b       StarCount*2
StarAge:             ds.b       StarCount*2
StarShade:           ds.b       StarCount
StarModeCounter:     ds.b       4
StarWorkEnd:

        ; DOS allocates this relocatable HUNK in Chip RAM. End labels keep the
        ; legacy Blitter edge accesses inside explicitly reserved storage.
                     section    DefjamDMA,bss_c
GraphicsDMA:
StarPlane0:          ds.b       8000
StarPlane1:          ds.b       8000
StarBack0:           ds.b       8000
StarBack1:           ds.b       8000
LogoPlane:           ds.b       $2800
LogoBlitStart   equ LogoPlane+$0d78
CopperProgram:       ds.b       $1000
                     ds.b       4
WaveHistory:         ds.b       $280
WaveHistoryTail equ WaveHistory+$200
WaveMasks:           ds.b       1000
                     ds.b       4
ScrollPlane:         ds.b       $1000
ScrollInsert    equ ScrollPlane+$28
GraphicsDMAEnd:

                     include    "src/music.s"
