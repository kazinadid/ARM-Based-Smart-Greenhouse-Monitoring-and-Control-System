;=====================================================================
; GreenSense-32  -  Module 9 : Energy Accounting
;=====================================================================
        THUMB

ZONE_BASE    EQU  0x20000000
Z_SIZE       EQU  40
Z_ACT        EQU  12
Z_ENERGY     EQU  32            ; 64-bit total, watt-seconds
RUN_BASE     EQU  0x20003300    ; per zone: 4 words of run-time (s)
                                ; order: heater, fan, pump, lamp

        AREA    |.text|, CODE, READONLY
        EXPORT  Energy_Reset
        EXPORT  Energy_Update
        EXPORT  Energy_ActuatorWh
        EXPORT  div64by32

;---------------------------------------------------------------------
; Energy_Reset : start a new day for one zone
; in : r0 = zone index (0 to 3)
;---------------------------------------------------------------------
Energy_Reset PROC
        LDR     r1, =RUN_BASE
        ADD     r1, r1, r0, LSL #4      ; 16 bytes per zone
        LDR     r2, =ZONE_BASE
        MOVS    r3, #Z_SIZE
        MLA     r2, r0, r3, r2
        MOVS    r0, #0
        STR     r0, [r1, #0]
        STR     r0, [r1, #4]
        STR     r0, [r1, #8]
        STR     r0, [r1, #12]
        STR     r0, [r2, #Z_ENERGY]
        STR     r0, [r2, #Z_ENERGY + 4]
        BX      lr
        ENDP

;---------------------------------------------------------------------
; Energy_Update : add elapsed time and recompute the zone total
; in  : r0 = zone index, r1 = seconds since the last call
; out : r1:r0 = total energy in watt-seconds
;---------------------------------------------------------------------
Energy_Update PROC
        PUSH    {r4-r7, lr}

        LDR     r4, =RUN_BASE
        ADD     r4, r4, r0, LSL #4
        LDR     r5, =ZONE_BASE
        MOVS    r2, #Z_SIZE
        MLA     r5, r0, r2, r5
        LDR     r6, [r5, #Z_ACT]

        ; run-time += (actuator bit) * seconds
        UBFX    r3, r6, #0, #1          ; heater
        LDR     r2, [r4, #0]
        MLA     r2, r3, r1, r2
        STR     r2, [r4, #0]

        UBFX    r3, r6, #1, #1          ; fan
        LDR     r2, [r4, #4]
        MLA     r2, r3, r1, r2
        STR     r2, [r4, #4]

        UBFX    r3, r6, #2, #1          ; pump
        LDR     r2, [r4, #8]
        MLA     r2, r3, r1, r2
        STR     r2, [r4, #8]

        UBFX    r3, r6, #3, #1          ; lamp
        LDR     r2, [r4, #12]
        MLA     r2, r3, r1, r2
        STR     r2, [r4, #12]

        ; total = sum of (run-time * power), 64-bit
        LDR     r7, =PowerTable
        MOVS    r0, #0                  ; total, low word
        MOVS    r1, #0                  ; total, high word
        MOVS    r6, #4
SumLoop
        LDR     r2, [r4], #4            ; seconds
        LDR     r3, [r7], #4            ; watts
        UMLAL   r0, r1, r2, r3          ; r1:r0 += r2 * r3
        SUBS    r6, r6, #1
        BNE     SumLoop

        STRD    r0, r1, [r5, #Z_ENERGY]
        POP     {r4-r7, pc}
        ENDP

;---------------------------------------------------------------------
; Energy_ActuatorWh : consumption of one actuator
; in  : r0 = zone index, r1 = 0 heater, 1 fan, 2 pump, 3 lamp
; out : r1:r0 = watt-hours
;---------------------------------------------------------------------
Energy_ActuatorWh PROC
        PUSH    {r4, lr}
        LDR     r2, =RUN_BASE
        ADD     r2, r2, r0, LSL #4
        LDR     r2, [r2, r1, LSL #2]    ; seconds
        LDR     r3, =PowerTable
        LDR     r3, [r3, r1, LSL #2]    ; watts
        UMULL   r0, r1, r2, r3          ; watt-seconds
        MOV     r2, #3600
        BL      div64by32
        POP     {r4, pc}
        ENDP

;---------------------------------------------------------------------
; div64by32 : unsigned shift-and-subtract division
; in  : r1:r0 = dividend, r2 = divisor (not 0)
; out : r1:r0 = quotient, r2 = remainder
;---------------------------------------------------------------------
div64by32 PROC
        PUSH    {r4, lr}
        MOVS    r3, #0                  ; remainder
        MOVS    r4, #64                 ; one pass per dividend bit
DivLoop
        ADDS    r0, r0, r0              ; shift r3:r1:r0 left by 1
        ADCS    r1, r1, r1
        ADCS    r3, r3, r3
        BCS     DivSubtract             ; remainder needed 33 bits
        CMP     r3, r2
        BLO     DivNext
DivSubtract
        SUBS    r3, r3, r2
        ORR     r0, r0, #1              ; set this quotient bit
DivNext
        SUBS    r4, r4, #1
        BNE     DivLoop
        MOV     r2, r3
        POP     {r4, pc}
        ENDP

        LTORG
        ALIGN
PowerTable
        DCD     1500, 60, 250, 400      ; watts
        END
