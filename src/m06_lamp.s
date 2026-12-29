
;=====================================================================
; GreenSense-32  -  Module 6 : Lamp Schedule
;=====================================================================
        THUMB

SENSOR_BASE  EQU  0x20003100   ; per zone: temp x10, lux (Module 2)
ZONE_BASE    EQU  0x20000000
Z_SIZE       EQU  40
Z_ACT        EQU  12
LUX_LIMIT    EQU  300
WINDOWS      EQU  3

        AREA    |.text|, CODE, READONLY
        EXPORT  Lamp_Update

;---------------------------------------------------------------------
; Lamp_Update : switch the lamp of one zone on or off
; in  : r0 = zone index (0 to 3), r1 = time in minutes (0 to 1439)
; out : r0 = lamp state (1 = on, 0 = off)
; A window includes its start minute and excludes its end minute.
;---------------------------------------------------------------------
Lamp_Update PROC
        PUSH    {r4-r7, lr}

        LDR     r4, =ScheduleTable
        MOVS    r5, #WINDOWS
        MOV     r12, #0                 ; 1 if inside any window

WindowLoop
        LDRH    r2, [r4], #2            ; r2 = start
        LDRH    r3, [r4], #2            ; r3 = end

        CMP     r1, r2                  ; time >= start ?
        ITE     HS
        MOVHS   r6, #1
        MOVLO   r6, #0

        CMP     r1, r3                  ; time < end ?
        ITE     LO
        MOVLO   r7, #1
        MOVHS   r7, #0

        CMP     r2, r3                  ; does it cross midnight ?
        ITE     LS
        ANDLS   r6, r6, r7              ; normal : both must be true
        ORRHI   r6, r6, r7              ; wraps  : either is enough

        ORR     r12, r12, r6
        SUBS    r5, r5, #100
        BNE     WindowLoop

        ; --- lamp stays off if there is enough natural light ---
        LDR     r2, =SENSOR_BASE
        ADD     r2, r2, r0, LSL #2
        LDRH    r3, [r2, #2]            ; lux
        CMP     r3, #LUX_LIMIT
        IT      HS
        MOVHS   r12, #0

        ; --- write bit 3 of the actuator word ---
        LDR     r2, =ZONE_BASE
        MOVS    r3, #Z_SIZE
        MLA     r2, r0, r3, r2
        LDR     r3, [r2, #Z_ACT]
        BFI     r3, r12, #3, #1         ; other bits are unchanged
        STR     r3, [r2, #Z_ACT]

        MOV     r0, r12
        POP     {r4-r7, pc}
        ENDP

        LTORG
        ALIGN
ScheduleTable
        DCW     360,  480               ; 06:00 - 08:00
        DCW     1020, 1260              ; 17:00 - 21:00
        DCW     1380, 120               ; 23:00 - 02:00
        ALIGN
        END
