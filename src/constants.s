; Memory Map Base Addresses

ZONES_BASE      EQU     0x20000000      ; 4 zone records x 40 bytes
FILTERS_BASE    EQU     0x20001000      ; 4 filter buffers x 32 bytes
GLOBALS_BASE    EQU     0x20002000      ; Alarm log ring + globals
ADC_RAW_BASE    EQU     0x20003000      ; Raw ADC: 4 halfwords per zone
HOURLY_T_BASE   EQU     0x20004000      ; 24 hourly temperatures(halfwords)

; Zone Record Layout

NUM_ZONES       EQU     4
ZONE_SIZE       EQU     40
FILTER_SIZE     EQU     32

Z_ID            EQU     0               ; 4 bytes (word): Zone ID
Z_NAME_PTR      EQU     4               ; 4 bytes (word): Pointer to string in Flash
Z_TARGET_T      EQU     8               ; 2 bytes (signed halfword): tenths of degreeC
Z_TARGET_H      EQU     10              ; 1 byte: Target humidity (%)
Z_MOIST_THR     EQU     11              ; 1 byte: Soil moisture threshold (%)
Z_ACTUATOR      EQU     12              ; 4 bytes (word): Actuator control word
Z_ALARMS        EQU     16              ; 4 bytes (word): Alarm flags
Z_FILTER_PTR    EQU     20              ; 4 bytes (word): Pointer to filter buffer
Z_FILT_T        EQU     24              ; 2 bytes (signed halfword): Filtered temp
Z_HUM           EQU     26              ; 1 byte: Humidity (%)
Z_MOIST         EQU     27              ; 1 byte: Soil moisture (%)
Z_IRR_STATE     EQU     28              ; 1 byte: Irrigation state (29 = padding)
Z_IRR_CNT       EQU     30              ; 2 bytes (halfword): Irrigation counter
Z_ENERGY        EQU     32              ; 8 bytes (64-bit): Energy in watt-seconds
