WaitRaster255:
        CMPI.B	#$ff,VHPOSR
        BNE.W	WaitRaster255
        BTST	#0,RasterHigh
        BNE.W	WaitRaster255
        RTS


; Composite each group of five 50-row masks into 14 word columns.
ShiftLogoRows:
        LEA	WaveMasks,A4
        LEA	WaveHistory,A5
        MOVEA.L	WaveTableCursor,A1
        MOVE.L	(A1)+,D0
        CMPI.L	#$000000ff,(A1)
        BNE.W	SaveWaveCursor
        MOVEA.L	#WaveSteps,A1
SaveWaveCursor:
        MOVE.L	A1,WaveTableCursor
        MOVE.L	D0,(A5)+
        LEA	LogoBlitStart,A0
        MOVEQ	#13,D6
NextLogoColumn:
        MOVEQ	#4,D5
BlitLogoSegment:
        jsr WaitBlitter
        MOVEA.L	A0,A2
        MOVE.W	#$0fac,BLTCON0
        MOVE.L	A2,BLTCPTH
        MOVE.L	A4,BLTAPTH
        ADDA.L	D0,A2
        MOVE.L	A2,BLTBPTH
        MOVE.L	A2,BLTDPTH
LaunchLogoBlit:
        MOVE.W	#$0c81,BLTSIZE
        ADDA.L	#$000000c8,A4
        MOVE.L	(A5)+,D0
        SUBQ.B	#1,D5
        BNE.W	BlitLogoSegment
        ADDQ.L	#2,A0
        LEA	WaveMasks,A4
        SUBQ.B	#1,D6
        BNE.W	NextLogoColumn
        RTS
WaitBlitter:
        tst.w DMACONR
        BTST	#6,DMACONR
        BNE.W	WaitBlitter
        RTS


; Shift the raster offset history, newest first.
DelayLogoWave:
        LEA	WaveHistoryTail,A0
ShiftWaveHistory:
        MOVE.L	(A0),4(A0)
        SUBA.L	#$00000004,A0
        CMPA.L	#WaveHistory-4,A0
        BNE.W	ShiftWaveHistory
        RTS

; Emit one WAIT, colour change and fine-scroll MOVE per logo line.
BuildRasterRows:
        MOVE.W	#$0032,D0
        MOVE.B	#$7c,D1
        MOVE.L	A0,CopperRows
EmitRasterRow:
        MOVE.B	D1,(A0)+
        ADDQ.B	#1,D1
        MOVE.B	#$e1,(A0)+
        MOVE.W	#$fffe,(A0)+
        MOVE.W	#$0192,(A0)+
        ADDA.L	#$00000002,A0
        MOVE.L	#$01020080,(A0)+
        SUBI.W	#$0001,D0
        BNE.W	EmitRasterRow
        LEA	CopperTailTemplate,A1
CopyCopperTail:
        MOVE.L	(A1)+,(A0)+
        CMPI.L	#$00000000,(A1)
        BNE.W	CopyCopperTail
        RTS


; Fill the original stepped RGB gradient into the raster rows.
PaintCopperGradient:
        MOVEA.L	A0,A1
        ADDA.L	#$00000006,A1
        MOVE.W	#$0700,D1
        JSR	RaiseGradient
RaiseGradient:
        MOVE.W	D1,(A1)
        ADDA.L	#$0000000c,A1
        ADDI.W	#$0001,D1
        MOVE.W	D1,D2
        ANDI.W	#$000f,D2
        CMP.W	#$000f,D2
        BEQ.W	LowerGradient
        MOVE.W	D1,(A1)
        ADDA.L	#$0000000c,A1
        ADDI.W	#$0010,D1
        MOVE.W	D1,D2
        ANDI.W	#$00f0,D2
        CMP.W	#$00f0,D2
        BEQ.W	LowerGradient
        MOVE.W	D1,(A1)
        ADDA.L	#$0000000c,A1
        ADDI.W	#$0100,D1
        MOVE.W	D1,D2
        ANDI.W	#$0f00,D2
        CMP.W	#$0f00,D2
        BEQ.W	LowerGradient
        JMP	RaiseGradient
LowerGradient:
        MOVE.W	D1,(A1)
        ADDA.L	#$0000000c,A1
        SUBQ.W	#1,D1
        MOVE.W	D1,D2
        ANDI.W	#$000f,D2
        CMP.W	#$000f,D2
        BEQ.W	GradientDone
        MOVE.W	D1,(A1)
        ADDA.L	#$0000000c,A1
        SUBI.W	#$0010,D1
        MOVE.W	D1,D2
        ANDI.W	#$00f0,D2
        CMP.W	#$00f0,D2
        BEQ.W	GradientDone
        MOVE.W	D1,(A1)
        ADDA.L	#$0000000c,A1
        SUBI.W	#$0100,D1
        MOVE.W	D1,D2
        ANDI.W	#$0f00,D2
        CMP.W	#$0f00,D2
        BEQ.W	GradientDone
        JMP	LowerGradient
GradientDone:
        RTS


; Propagate the fine-scroll pattern down the Copper list.
AdvanceFineScroll:
        MOVEA.L	CopperRows,A1
        MOVE.B	#$30,D0
        CLR.L	D1
ShiftFineScrollRows:
        MOVE.B	23(A1,D1.W),11(A1,D1.W)
        ADDI.W	#$000c,D1
        SUBI.B	#$01,D0
        BNE.W	ShiftFineScrollRows
        MOVEA.L	FineScrollCursor,A0
        MOVE.B	(A0),11(A1,D1.W)
        BCHG	#4,EffectFlags
        BNE.W	StoreFineScrollCursor
        ADDA.L	#$00000001,A0
        CMPI.B	#$0f,(A0)
        BNE.W	StoreFineScrollCursor
        MOVEA.L	#FineScrollWave,A0
StoreFineScrollCursor:
        MOVE.L	A0,FineScrollCursor
        RTS


; Project the points, then optionally rotate them for the next frame.
StepStarfield:
        JSR	AdvanceStars(PC)
        JSR	AdvanceStarMode(PC)
        BTST	#1,EffectFlags
        BEQ.W	StarsDone
        JSR	RotateStarfield(PC)
StarsDone:
        RTS


; Seed 60 stars from the original pair of deterministic tables.
SeedStarfield:
        LEA	StarState,A2
        LEA	StarDepthStep,A4
        MOVE.B	#$3c,D0
SeedNextStar:
        JSR	SeedStar(PC)
        ADDQ.L	#2,A4
        ADDQ.L	#6,A2
        SUBQ.B	#1,D0
        BNE.W	SeedNextStar
        RTS

SeedStar:
        MOVEM.L	D0-D1/A0-A1/A3,-(A7)
        MOVEA.L	SeedXCursor,A0
        MOVEA.L	SeedYCursor,A1
        CLR.L	D0
        CLR.L	D1
        MOVE.B	(A0)+,D0
        MOVE.B	(A1)+,D1
        SUBI.W	#$0080,D0
        SUBI.W	#$0080,D1
        MOVE.W	D0,(A2)
        MOVE.W	D1,2(A2)
        MOVE.W	#$36b0,4(A2)
        ANDI.B	#$1f,1(A4)
        ADDI.B	#$c8,1(A4)
        CMPI.B	#$ff,(A0)
        BNE.W	CheckSecondSeed
        LEA	StarSeedX,A0
CheckSecondSeed:
        CMPI.B	#$ff,(A1)
        BNE.W	StoreSeeds
        LEA	StarSeedY,A1
StoreSeeds:
        LEA	SeedXCursor,A3
        MOVE.L	A0,(A3)
        LEA	SeedYCursor,A3
        MOVE.L	A1,(A3)
        MOVEM.L	(A7)+,D0-D1/A0-A1/A3
        RTS

; Cycle the starfield rotation modes on the original update counter.
AdvanceStarMode:
        ADDQ.B	#1,StarModeCounter
        CMPI.B	#$46,StarModeCounter
        BNE.W	StarReturn
        CLR.B	StarModeCounter
        MOVEA.L	StarModeCursor,A0
        MOVE.B	(A0)+,D0
        CMPI.B	#$ff,(A0)
        BNE.W	ModeRotateA
        LEA	StarModes,A0
ModeRotateA:
        CMP.B	#$00,D0
        BNE.W	ModeRotateB
        BCLR	#1,EffectFlags
ModeRotateB:
        CMP.B	#$01,D0
        BNE.W	StoreNextMode
        BSET	#3,EffectFlags
        BSET	#1,EffectFlags
StoreNextMode:
        CMP.B	#$02,D0
        BNE.W	SaveModeCursor
        BCLR	#3,EffectFlags
        BSET	#1,EffectFlags
SaveModeCursor:
        MOVE.L	A0,StarModeCursor
        RTS


; Plot the projected stars into the two 320 x 200 bitplanes.
DrawStars:
        MOVE.B	#$3c,D4
        LEA	ProjectedStars,A1
        LEA	StarShade,A2
DrawNextStar:
        MOVEA.L	#StarPlane0,A0
        MOVE.B	(A2)+,D3
        ADDQ.B	#1,D3
        MOVE.W	(A1)+,D0
        MOVE.W	(A1)+,D1
        ADDI.W	#$0096,D0
        ADDI.W	#$0064,D1
        JSR	PlotStar(PC)
        SUBQ.B	#1,D4
        BNE.W	DrawNextStar
        RTS

; Perspective projection and depth/brightness progression for each point.
AdvanceStars:
        MOVE.B	#$3c,D4
        LEA	ProjectedStars,A1
        LEA	StarState,A2
        LEA	StarDepthStep,A4
        LEA	StarAge,A5
        LEA	StarShade,A6
AdvanceNextStar:
        CMPI.B	#$ff,(A6)
        BNE.W	MoveStarDepth
        CLR.W	(A5)
        CLR.B	(A6)
        JSR	SeedStar(PC)
MoveStarDepth:
        MOVE.W	(A4),D3
        SUB.W	D3,4(A2)
        CMPI.W	#$0000,4(A2)
        BNE.W	CheckStarDepth
        MOVE.W	#$0002,4(A2)
CheckStarDepth:
        CMPI.W	#$3a98,4(A2)
        BCS.W	ProjectStar
        MOVE.W	#$0002,4(A2)
ProjectStar:
        MOVE.W	(A2),D0
        MULS	#$0bb8,D0
        DIVS	4(A2),D0
        MOVE.W	D0,(A1)
        MOVE.W	2(A2),D1
        MULS	#$0bb8,D1
        DIVS	4(A2),D1
        MOVE.W	D1,2(A1)
        ADD.W	D3,(A5)
        CMPI.W	#$1194,(A5)
CheckStarAge:
        BCS.W	NextStar
        CLR.W	(A5)
        CMPI.B	#$02,(A6)
        BEQ.W	NextStar
        ADDQ.B	#1,(A6)
NextStar:
        ADDQ.L	#4,A1
        ADDQ.L	#6,A2
        ADDQ.L	#2,A4
        ADDQ.L	#2,A5
        ADDQ.L	#1,A6
        SUBQ.B	#1,D4
        BNE.W	AdvanceNextStar
StarReturn:
        RTS
PlotStar:
        CMP.W	#$0140,D0
        BCC.W	RetireStar
        CMP.W	#$00c8,D1
        BCC.W	RetireStar
        MOVE.W	D0,D2
        LSR.W	#3,D0
        ANDI.W	#$0007,D2
        MULU	#$0028,D1
        ADD.W	D0,D1
        EORI.W	#$00ff,D2
        BTST	#0,D3
        BEQ.W	PlotStarPlane1
        BSET	D2,0(A0,D1.W)
PlotStarPlane1:
        ADDA.L	#$00001f40,A0
        BTST	#1,D3
        BEQ.W	PlotDone
        BSET	D2,0(A0,D1.W)
PlotDone:
        RTS
RetireStar:
        MOVE.B	#$ff,-1(A2)
        RTS


; Apply the original integer rotation step to each star.
RotateStarfield:
        MOVE.B	#$3c,D4
        LEA	StarState,A0
RotateNextStar:
        MOVE.W	(A0),D0
        MOVE.W	2(A0),D1
        ASL.W	#2,D1
        ASL.W	#2,D0
        BTST	#3,EffectFlags
        BNE.W	NegateStarY
        NEG.W	D0
        BRA.W	ApplyStarRotation
NegateStarY:
        NEG.W	D1
ApplyStarRotation:
        ASR.W	#7,D0
        ASR.W	#7,D1
        ADD.W	D1,(A0)
        ADD.W	D0,2(A0)
        ADDQ.L	#6,A0
        SUBQ.B	#1,D4
        BNE.W	RotateNextStar
        RTS

; Translate a text byte to a glyph and insert eight rows at the right edge.
SupplyScrollCharacter:
        MOVEA.L	ScrollTextCursor,A0
        MOVE.B	(A0)+,D0
        MOVE.L	A0,ScrollTextCursor
        CMPI.B	#$ff,(A0)
        BNE.W	FindScrollGlyph
        MOVE.L	#ScrollText,ScrollTextCursor
FindScrollGlyph:
        ANDI.W	#$00ff,D0
        cmpi.b  #$61,d0
        blo.s   .checkGlyph
        cmpi.b  #$7a,d0
        bhi.s   .checkGlyph
        subi.b  #$20,d0
.checkGlyph:
        cmpi.b  #$20,d0
        blo.s   .space
        cmpi.b  #$5f,d0
        bls.s   .drawGlyph
.space:
        moveq   #$20,d0
.drawGlyph:
        subi.b  #$20,d0
        JSR	SelectGlyph
        LEA	ScrollInsert,A1
        MOVEQ	#7,D1
CopyGlyphRows:
        MOVE.B	(A0),(A1)
        ADDA.L	#$00000020,A0
        ADDA.L	#$0000002a,A1
        SUBQ.B	#1,D1
        BNE.W	CopyGlyphRows
        RTS
SelectGlyph:
        LEA	ScrollFont,A0
        MOVE.B	D0,D1
        LSR.B	#5,D0
        ANDI.B	#$1f,D1
        TST.B	D0
        BEQ.W	CheckGlyphColumn
AdvanceGlyphBand:
        ADDA.L	#$000000e0,A0
        SUBQ.B	#1,D0
        BNE.W	AdvanceGlyphBand
CheckGlyphColumn:
        TST.B	D1
        BEQ.W	GlyphFound
AdvanceGlyphColumn:
        ADDQ.L	#1,A0
        SUBQ.B	#1,D1
        BNE.W	AdvanceGlyphColumn
GlyphFound:
        RTS

; Shift the shared top/bottom scroller with the original two-pixel Blitter shift.
ShiftScrollBitmap:
        MOVEM.L	D0-D7/A0-A6,-(A7)
        jsr WaitBlitter
        CLR.W	BLTCON1
        MOVE.L	#$ffffffff,BLTAFWM
        CLR.L	BLTAMOD
        CLR.L	BLTDMOD
        MOVE.W	#$e9f0,BLTCON0
        MOVE.L	#ScrollPlane,BLTAPTH
        MOVE.L	#ScrollPlane-2,BLTDPTH
        MOVE.W	#$0215,BLTSIZE
        ADDI.W	#$0001,ScrollStepCounter
        CMPI.W	#$0004,ScrollStepCounter
        BNE.W	ScrollDone
        CLR.W	ScrollStepCounter
        JSR	SupplyScrollCharacter
ScrollDone:
        MOVEM.L	(A7)+,D0-D7/A0-A6
        RTS
