GET     constants.s
                EXPORT  init_zones

                AREA    ConstData, DATA, READONLY

Zone1Name   	DCB "Zone 1", 0
Zone2Name   	DCB "Zone 2", 0
Zone3Name   	DCB "Zone 3", 0
Zone4Name   	DCB "Zone 4", 0
				ALIGN                           

; Zone Template Table: 1-row/zone (ID, NamePtr, TargetT, TargetH, MoistThr, FilterPtr)
ZoneTemplates
				; Zone 1: T=23.4C (234), H=55%, M=38%
				DCD     1, Zone1Name
				DCW     234
				DCB     55, 38
				DCD     FILTERS_BASE + (0 * FILTER_SIZE)

				; Zone 2: T=22.0C (220), H=65%, M=35%
				DCD     2, Zone2Name
				DCW     220
				DCB     65, 35
				DCD     FILTERS_BASE + (1 * FILTER_SIZE)

				; Zone 3: T=24.0C (240), H=55%, M=45%
				DCD     3, Zone3Name
				DCW     240
				DCB     55, 45
				DCD     FILTERS_BASE + (2 * FILTER_SIZE)

				; Zone 4: T=20.0C (200), H=70%, M=50%
				DCD     4, Zone4Name
				DCW     200
				DCB     70, 50
				DCD     FILTERS_BASE + (3 * FILTER_SIZE)
				ALIGN

				AREA    Code, CODE, READONLY
				THUMB
init_zones
				PUSH    {R4-R7, LR}

				LDR     R0, =ZONES_BASE         ; Destination: 0x20000000
				LDR     R1, =ZoneTemplates      ; Source: Flash template table
				MOVS    R2, #0                  ; Zone index i = 0
				MOVS    R7, #0                  ; Zero value for clearing fields

init_zone_loop
				; Copy ID (word)
				LDR     R3, [R1], #4
				STR     R3, [R0, #Z_ID]

				; Copy Name pointer (word)
				LDR     R3, [R1], #4
				STR     R3, [R0, #Z_NAME_PTR]

				; Copy Target Temperature (halfword, signed)
				LDRSH   R3, [R1], #2
				STRH    R3, [R0, #Z_TARGET_T]

				; Copy Target Humidity (byte)
				LDRB    R3, [R1], #1
				STRB    R3, [R0, #Z_TARGET_H]

				; Copy Moisture Threshold (byte)
				LDRB    R3, [R1], #1
				STRB    R3, [R0, #Z_MOIST_THR]

				; Clear runtime fields
				STR     R7, [R0, #Z_ACTUATOR]
				STR     R7, [R0, #Z_ALARMS]

				; Copy Filter Buffer pointer (word)
				LDR     R3, [R1], #4
				STR     R3, [R0, #Z_FILTER_PTR]

				; Clear extension fields
				STRH    R7, [R0, #Z_FILT_T]
				STRB    R7, [R0, #Z_IRR_STATE]
				STRH    R7, [R0, #Z_IRR_CNT]
				STRB    R7, [R0, #Z_HUM]
				STRB    R7, [R0, #Z_MOIST]
				STR     R7, [R0, #Z_ENERGY]
				STR     R7, [R0, #Z_ENERGY + 4]

				ADD     R0, R0, #ZONE_SIZE      ; Next zone record (+40 bytes)
				ADDS    R2, R2, #1
				CMP     R2, #NUM_ZONES
				BLO     init_zone_loop

				; Clear all 4 filter buffers (4 x 32 bytes = 128 bytes = 32 words)
				LDR     R4, =FILTERS_BASE
				MOVS    R5, #32                 ; Word count
clear_filt_loop
				STR     R7, [R4], #4
				SUBS    R5, R5, #1
				BNE     clear_filt_loop

				POP     {R4-R7, PC}

                END
