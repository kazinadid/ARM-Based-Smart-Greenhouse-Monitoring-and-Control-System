;=====================================================================
; GreenSense-32  -  Module 10 : UART Status Dashboard
; Target : STM32F103 (Cortex-M3), USART1, TX = PA9, 9600 8N1, 8 MHz
;=====================================================================
        THUMB

;---------------- Peripheral registers -------------------------------
RCC_APB2ENR  EQU  0x40021018
GPIOA_CRH    EQU  0x40010804
USART1_BASE  EQU  0x40013800
USART_SR     EQU  0x00
USART_DR     EQU  0x04
USART_BRR    EQU  0x08
USART_CR1    EQU  0x0C

;---------------- Zone record layout (must match Module 1) -----------
ZONE_BASE    EQU  0x20000000
ZONE_COUNT   EQU  4
Z_ID         EQU  0           ; word
Z_NAME       EQU  4           ; word, pointer to string
Z_TTARGET    EQU  8           ; signed halfword, tenths of C
Z_HTARGET    EQU  10          ; byte, %
Z_SOIL_TH    EQU  11          ; byte, %
Z_ACT        EQU  12          ; word, actuator control word
Z_ALARM      EQU  16          ; word, alarm flags
Z_FILTPTR    EQU  20          ; word, filter buffer pointer
Z_TEMP       EQU  24          ; signed halfword, filtered temp x10
Z_HUM        EQU  26          ; byte, humidity %
Z_MOIST      EQU  27          ; byte, soil moisture %
Z_IRR_STATE  EQU  28          ; byte   (Module 5)
Z_IRR_CNT    EQU  30          ; halfword (Module 5)
Z_ENERGY     EQU  32          ; 64-bit, watt-seconds (Module 9)
Z_SIZE       EQU  40

        AREA    |.text|, CODE, READONLY

        EXPORT  UART_Init
        EXPORT  UART_PutChar
        EXPORT  UART_PrintString
        EXPORT  UART_PrintUDec
        EXPORT  UART_PrintDec
        EXPORT  UART_PrintTemp
        EXPORT  UART_NewLine
        EXPORT  Dashboard_Print
        IMPORT  div64by32           ; from Module 9

;---------------------------------------------------------------------
; UART_Init : enable clocks, set PA9 as TX, start USART1
;---------------------------------------------------------------------
UART_Init PROC
        LDR     r0, =RCC_APB2ENR
        LDR     r1, [r0]
        ORR     r1, r1, #(1 << 2)       ; GPIOA clock
        ORR     r1, r1, #(1 << 14)      ; USART1 clock
        STR     r1, [r0]

        LDR     r0, =GPIOA_CRH
        LDR     r1, [r0]
        MOVS    r2, #0x0B               ; alternate push-pull, 50 MHz
        BFI     r1, r2, #4, #4          ; PA9 field is bits 7:4
        STR     r1, [r0]

        LDR     r0, =USART1_BASE
        LDR     r1, =0x0341             ; 8 MHz / 9600
        STR     r1, [r0, #USART_BRR]
        LDR     r1, =0x2008             ; UE (bit 13) + TE (bit 3)
        STR     r1, [r0, #USART_CR1]
        BX      lr
        ENDP

;---------------------------------------------------------------------
; UART_PutChar : r0 = character
;---------------------------------------------------------------------
UART_PutChar PROC
        LDR     r1, =USART1_BASE
PutWait
        LDR     r2, [r1, #USART_SR]
        TST     r2, #(1 << 7)           ; TXE: transmit register empty?
        BEQ     PutWait
        STR     r0, [r1, #USART_DR]
        BX      lr
        ENDP

;---------------------------------------------------------------------
; UART_PrintString : r0 = address of zero-terminated string
;---------------------------------------------------------------------
UART_PrintString PROC
        PUSH    {r4, lr}
        MOV     r4, r0
StrLoop
        LDRB    r0, [r4], #1            ; read byte, then advance
        CBZ     r0, StrDone
        BL      UART_PutChar
        B       StrLoop
StrDone
        POP     {r4, pc}
        ENDP

;---------------------------------------------------------------------
; UART_PrintUDec : r0 = unsigned 32-bit number
;---------------------------------------------------------------------
UART_PrintUDec PROC
        PUSH    {r4, r5, lr}
        MOVS    r4, #0                  ; digit count
        MOVS    r5, #10
UDecSplit
        UDIV    r1, r0, r5              ; r1 = n / 10
        MLS     r2, r1, r5, r0          ; r2 = n - r1*10
        ADDS    r2, r2, #'0'
        PUSH    {r2}                    ; digits come out backwards
        ADDS    r4, r4, #1
        MOVS    r0, r1
        BNE     UDecSplit
UDecSend
        POP     {r0}                    ; stack reverses the order
        BL      UART_PutChar
        SUBS    r4, r4, #1
        BNE     UDecSend
        POP     {r4, r5, pc}
        ENDP

;---------------------------------------------------------------------
; UART_PrintDec : r0 = signed 32-bit number
;---------------------------------------------------------------------
UART_PrintDec PROC
        PUSH    {r4, lr}
        MOV     r4, r0
        CMP     r4, #0
        BGE     DecPositive
        MOVS    r0, #'-'
        BL      UART_PutChar
        RSBS    r4, r4, #0              ; r4 = -r4
DecPositive
        MOV     r0, r4
        BL      UART_PrintUDec
        POP     {r4, pc}
        ENDP

;---------------------------------------------------------------------
; UART_PrintTemp : r0 = signed temperature in tenths, prints xx.x C
;---------------------------------------------------------------------
UART_PrintTemp PROC
        PUSH    {r4, r5, lr}
        MOV     r4, r0
        CMP     r4, #0
        BGE     TempPositive
        MOVS    r0, #'-'                ; sign first, so -0.5 is correct
        BL      UART_PutChar
        RSBS    r4, r4, #0
TempPositive
        MOVS    r1, #10
        UDIV    r0, r4, r1              ; whole degrees
        MLS     r5, r0, r1, r4          ; tenths digit
        BL      UART_PrintUDec
        MOVS    r0, #'.'
        BL      UART_PutChar
        ADD     r0, r5, #'0'
        BL      UART_PutChar
        LDR     r0, =sDegC
        BL      UART_PrintString
        POP     {r4, r5, pc}
        ENDP

;---------------------------------------------------------------------
; UART_NewLine : carriage return + line feed
;---------------------------------------------------------------------
UART_NewLine PROC
        PUSH    {lr}
        MOVS    r0, #13
        BL      UART_PutChar
        MOVS    r0, #10
        BL      UART_PutChar
        POP     {pc}
        ENDP

;---------------------------------------------------------------------
; PrintOnOff : r0 = label address, r1 = state (0 or 1)
;---------------------------------------------------------------------
PrintOnOff PROC
        PUSH    {r4, lr}
        MOV     r4, r1
        BL      UART_PrintString        ; label
        LDR     r0, =OnOffTable
        LDR     r0, [r0, r4, LSL #2]    ; table[state]
        BL      UART_PrintString
        POP     {r4, pc}
        ENDP

;---------------------------------------------------------------------
; Dashboard_Print : print the status of all zones
;---------------------------------------------------------------------
Dashboard_Print PROC
        PUSH    {r4, r5, r6, lr}
        LDR     r4, =ZONE_BASE          ; current record
        MOVS    r5, #ZONE_COUNT

        LDR     r0, =sTitle
        BL      UART_PrintString

ZoneLoop
        ; --- zone ID and name ---
        LDR     r0, =sZone
        BL      UART_PrintString
        LDR     r0, [r4, #Z_ID]
        BL      UART_PrintUDec
        MOVS    r0, #' '
        BL      UART_PutChar
        LDR     r0, [r4, #Z_NAME]
        CMP     r0, #0
        BEQ     NoName
        BL      UART_PrintString
NoName
        BL      UART_NewLine

        ; --- temperature (signed) ---
        LDR     r0, =sTemp
        BL      UART_PrintString
        LDRSH   r0, [r4, #Z_TEMP]       ; sign-extend 16 -> 32 bits
        BL      UART_PrintTemp
        BL      UART_NewLine

        ; --- humidity and moisture ---
        LDR     r0, =sHum
        BL      UART_PrintString
        LDRB    r0, [r4, #Z_HUM]
        BL      UART_PrintUDec
        LDR     r0, =sMoist
        BL      UART_PrintString
        LDRB    r0, [r4, #Z_MOIST]
        BL      UART_PrintUDec
        LDR     r0, =sPercent
        BL      UART_PrintString
        BL      UART_NewLine

        ; --- actuators ---
        LDR     r6, [r4, #Z_ACT]
        LDR     r0, =sHeater
        UBFX    r1, r6, #0, #1
        BL      PrintOnOff
        LDR     r0, =sFan
        UBFX    r1, r6, #1, #1
        BL      PrintOnOff
        LDR     r0, =sSpeed
        BL      UART_PrintString
        UBFX    r0, r6, #4, #4          ; fan speed 0-15
        BL      UART_PrintUDec
        MOVS    r0, #')'
        BL      UART_PutChar
        LDR     r0, =sPump
        UBFX    r1, r6, #2, #1
        BL      PrintOnOff
        LDR     r0, =sLamp
        UBFX    r1, r6, #3, #1
        BL      PrintOnOff
        BL      UART_NewLine

        ; --- number of pending alarms (count the 1 bits) ---
        LDR     r0, =sAlarms
        BL      UART_PrintString
        LDR     r1, [r4, #Z_ALARM]
        UBFX    r1, r1, #0, #8          ; alarm bits 7..0 only
        MOVS    r0, #0
CountLoop
        CBZ     r1, CountDone
        SUBS    r2, r1, #1
        ANDS    r1, r1, r2              ; clears the lowest 1 bit
        ADDS    r0, r0, #1
        B       CountLoop
CountDone
        BL      UART_PrintUDec
        BL      UART_NewLine

        ; --- energy: Wh = Ws / 3600 ---
        LDR     r0, =sEnergy
        BL      UART_PrintString
        LDRD    r0, r1, [r4, #Z_ENERGY] ; r1:r0 = watt-seconds
        MOV     r2, #3600
        BL      div64by32               ; r1:r0 = quotient
        BL      UART_PrintUDec          ; a day's Wh fits in r0
        LDR     r0, =sWh
        BL      UART_PrintString
        BL      UART_NewLine

        ADDS    r4, r4, #Z_SIZE         ; next record
        SUBS    r5, r5, #1
        BNE     ZoneLoop

        POP     {r4, r5, r6, pc}
        ENDP

        LTORG

;---------------- String table and text ------------------------------
        ALIGN
OnOffTable
        DCD     sOff, sOn

sOff     DCB    "OFF", 0
sOn      DCB    "ON", 0
sTitle   DCB    13, 10, "=== GreenSense-32 Status ===", 13, 10, 0
sZone    DCB    "Zone ", 0
sTemp    DCB    "  Temp    : ", 0
sDegC    DCB    " C", 0
sHum     DCB    "  Humidity: ", 0
sMoist   DCB    " %  Moisture: ", 0
sPercent DCB    " %", 0
sHeater  DCB    "  Heater: ", 0
sFan     DCB    "  Fan: ", 0
sSpeed   DCB    " (speed ", 0
sPump    DCB    "  Pump: ", 0
sLamp    DCB    "  Lamp: ", 0
sAlarms  DCB    "  Pending alarms: ", 0
sEnergy  DCB    "  Energy today  : ", 0
sWh      DCB    " Wh", 0

        ALIGN
        END
