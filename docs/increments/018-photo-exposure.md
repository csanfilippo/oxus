# Increment 18 — Photo search by exposure settings

**Status:** Planned

## Goal

Find photos by f-number, shutter speed and ISO, so a request like "shots at f/1.4" works. Each result also carries its exposure settings.

## Contract

To be settled in its interview. Exact values first; ranges are increment 20 (decided 2026-12-04).

## Out of scope

Focal length (increment 19), numeric ranges (increment 20), exposure program, metering mode, white balance and flash.

## Design

Measured with `mdfind` on 2026-12-04:

- `kMDItemFNumber == 2.8` matches (2 photos); `kMDItemISOSpeed` holds whole numbers.
- **Shutter speed cannot be matched exactly:** `kMDItemExposureTimeSeconds == 0.01666666666666667`, the value `mdls` prints for 1/60, matches nothing, while `>= 0.0166 && <= 0.0167` matches 366 photos. A shutter speed needs a tolerance even when the user gives a single value.
- **`kMDItemAperture` is not the f-number:** it holds the APEX value (8.6 for f/20).

## Open decisions

- How shutter speed is written by the client (seconds, or fractions like `1/60`).
- The tolerance for shutter speed.
