# Increment 18 — Photo search by focal length

**Status:** Planned

## Goal

Find photos by focal length, actual or 35mm-equivalent, so a request like "shots at 23mm" works across sensor sizes. Each result also carries its focal length.

## Contract

To be settled in its interview. Exact values first; ranges are increment 19.

## Out of scope

Numeric ranges (increment 19).

## Design

Measured with `mdfind` on 2026-12-04: `kMDItemFocalLength == 19.2` matches 25 photos, and `kMDItemFocalLength35mm` holds whole numbers (29 for 19.2mm on an X-T4).

## Open decisions

- Whether the client asks for the actual focal length, the 35mm-equivalent, or either.

## Risks

- **Zoom lenses record intermediate values** (19.2mm), so an exact focal length misses most zoom shots until ranges arrive in increment 19.
