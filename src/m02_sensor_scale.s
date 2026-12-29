;=====================================================================
; GreenSense-32  -  Module 2 : Sensor Acquisition and Scaling
;=====================================================================
        THUMB

RAW_BASE     EQU  0x20003000   ; per zone: temp, hum, moist, light
SENSOR_BASE  EQU  0x20003100   ; per zone: temp x10 (s16), lux (u16)
ZONE_BASE    EQU  0x20000000
Z_SIZE       EQU  40
Z_ALARM      EQU  16
Z_HUM        EQU  26
Z_MOIST      EQU  27
ADC_MAX      EQU  4095
ALARM_ADC_RANGE EQU (1 << 2)   ; team must agree on this bit

        AREA    |.text|, CODE, READONLY
        EXPORT  Sensor_Acquire

;---------------------------------------------------------------------
; Sensor_Acquire : read and convert the 4 sensors of one zone
; in  : r0 = zone index (0 to 3)
; out : r0 = bad-channel mask (bit0 temp, bit1 hum,
;            bit2 moisture, bit3 light), 0 = all good
; A bad reading is ignored: the old converted value is kept.
;---------------------------------------------------------------------
Sensor_Acquire PROC
        PUSH    {r4-r7, lr}

        LDR     r4, =RAW_BASE
        ADD     r4, r4, r0, LSL #3      ; 4 halfwords = 8 bytes
        LDR     r7, =SENSOR_BASE
        ADD     r7, r7, r0, LSL #2      ; 2 halfwords = 4 bytes
        LDR     r5, =ZONE_BASE
        MOVS    r1, #Z_SIZE
        MLA     r5, r0, r1, r5          ; r5 = base + index * 40

        MOVW    r6, #ADC_MAX
        MOVS    r0, #0                  ; bad-channel mask

        ; --- temperature: raw * 600 / 4095 - 100 ---
        LDRH    r1, [r4, #0]
        CMP     r1, r6
        BHI     BadTemp
        MOVW    r2,#600
        MUL     r1, r1, r2              ; multiply BEFORE dividing
        UDIV    r1, r1, r6
        SUBS    r1, r1, #100            ; may become negative
        STRH    r1, [r7, #0]
        B       DoHum
BadTemp
        ORR     r0, r0, #1

        ; --- humidity: raw * 100 / 4095 ---
DoHum
        LDRH    r1, [r4, #2]
        CMP     r1, r6
        BHI     BadHum
        MOVS    r2, #100
        MUL     r1, r1, r2
        UDIV    r1, r1, r6
        STRB    r1, [r5, #Z_HUM]
        B       DoMoist
BadHum
        ORR     r0, r0, #2

        ; --- soil moisture: raw * 100 / 4095 ---
DoMoist
        LDRH    r1, [r4, #4]
        CMP     r1, r6
        BHI     BadMoist
        MOVS    r2,#100
        MUL     r1, r1, r2
        UDIV    r1, r1, r6
        STRB    r1, [r5, #Z_MOIST]
        B       DoLight
BadMoist
        ORR     r0, r0, #4

        ; --- light: raw * 1000 / 4095 ---
DoLight
        LDRH    r1, [r4, #6]
        CMP     r1, r6
        BHI     BadLight
        MOVW    r2,#1000
        MUL     r1, r1, r2
        UDIV    r1, r1, r6
        STRH    r1, [r7, #2]
        B       CheckRange
BadLight
        ORR     r0, r0, #8

        ; --- raise ADC_RANGE if any channel was bad ---
CheckRange
        CBZ     r0, AcqDone
        LDR     r1, [r5, #Z_ALARM]
        ORR     r1, r1, #ALARM_ADC_RANGE
        STR     r1, [r5, #Z_ALARM]
AcqDone
        POP     {r4-r7, pc}
        ENDP

        LTORG
        ALIGN
        END
