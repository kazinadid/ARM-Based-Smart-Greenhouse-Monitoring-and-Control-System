# ARM-Based Smart Greenhouse Monitoring and Control System

**GreenSense-32**: embedded greenhouse controller written in pure ARM Assembly (Cortex-M, Keil uVision).
CSE 2106: Microprocessor and Assembly Language Lab, University of Dhaka (2nd Year 1st Semester, 2026).

## Overview

Reads simulated 12-bit ADC sensors (temperature, humidity, soil moisture, light) for 4 zones, filters the data, controls actuators, raises prioritised alarms, and reports status over UART. Every module is a subroutine called with `BL`.

## Modules

| # | Module | Key features |
|---|--------|--------------|
| 1 | Zone record init | 4 zones from `0x20000000`, aligned struct |
| 2 | Sensor scaling | ADC from `0x20003000`, ignore values > 4095 |
| 3 | Moving-average filter | 8-sample circular buffer, running sum |
| 4 | Heater/fan control | Hysteresis, `BFI`/`BFC`/`UBFX` |
| 5 | Irrigation | IDLE/WATERING/COOLDOWN state machine |
| 6 | Lamp schedule | 3 windows, midnight wrap, `CMP` + `IT` |
| 7 | Alarms | Priority via `CLZ`, `BIC`, 16-record ring log |
| 8 | Statistics/trend | Min/max/mean over 24 h from `0x20004000` |
| 9 | Energy accounting | 64-bit `UMLAL`, `div64by32` |
| 10 | UART dashboard | Print string, signed decimal, newline |
| 11 | Self-test/watchdog | Fault detection, Flash error record |

## Memory Map

| Address | Content |
|---------|---------|
| `0x20000000` | Zone records |
| `0x20003000` | Raw ADC data (4 halfwords per zone) |
| `0x20004000` | 24 hourly temperatures |

Zone field offsets: see [`docs/field_offsets.md`](docs/field_offsets.md).

## Project Structure

```text
src/    assembly modules (m01 to m11, main, startup)
inc/    constants, memory map, zone offsets
data/   simulated sensor data and strings
tests/  expected values and test cases
docs/   field offsets, flowchart, report
```

## Build and Run

1. Open `GreenSense32.uvprojx` in Keil uVision.
2. Select the target device and build.
3. Start a debug session, then load the test data into memory.
4. Run and view the output on the UART terminal.

## Verification

- Raw ADC `2048` gives temperature `200` (20.0 °C)
- `9 000 000 000 Ws` gives `2 500 000 Wh`

## Team

- Samiul Nasif Tayem (FH-09)
-  Hassan Anshu(FH-17)
- Kazi Nadid Hossain (FH-62)
