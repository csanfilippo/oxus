# Increment 19 — Photo search by numeric ranges

**Status:** Planned

## Goal

Find photos by a minimum and/or maximum f-number, shutter speed, ISO and focal length, so requests like "ISO 3200 and above" or "wide-angle shots between 16 and 24mm" work.

## Contract

To be settled in its interview.

## Design

Measured with `mdfind` on 2026-12-04: `kMDItemISOSpeed >= 3200` matches 164 photos and `kMDItemFocalLength >= 16 && kMDItemFocalLength <= 24` matches 1,227.

## Open decisions

- Whether a range replaces the exact value of increments 17 and 18 or sits beside it.
- Whether the range shape follows the one chosen for capture dates in increment 16.
