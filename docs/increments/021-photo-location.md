# Increment 21 — Photo search by location

**Status:** Planned

## Goal

Find photos by where they were taken, so a request like "photos taken in Milan" works. Each result also carries its location.

## Contract

To be settled in its interview.

## Design

Measured with `mdfind` and `mdls` on 2026-12-06:

- **Coordinates are indexed:** `kMDItemLatitude`, `kMDItemLongitude` and `kMDItemAltitude` (`IMG_2267.jpg`: 45.45188, 9.1358805, 129). 112 indexed photos carry them, against 2,526 with a camera model.
- **Coordinate ranges work:** `kMDItemLatitude >= 45.4 && kMDItemLatitude <= 45.5 && kMDItemLongitude >= 9.1 && kMDItemLongitude <= 9.3` matches 87 photos.
- **Place names are almost never indexed:** `kMDItemCity == *` matches 3 files and `kMDItemCountry == *` matches 7. Spotlight does not reverse-geocode; these attributes come only from IPTC metadata written into the file.

## Open decisions

- How the client expresses a place: coordinates it resolves itself, or a place name.
- Whether to search by bounding box, by distance from a point, or both.

## Risks

- **Low coverage.** Only 112 of 2,526 camera photos carry coordinates, so most searches by location will miss photos that were taken there. Phone photos probably sit in the Photos library, which Spotlight does not index file by file; not verified.
- **Spotlight compares ranges, not distances.** A distance from a point is not a Spotlight predicate.
- A location is a pair of ranges: the range shape should fit the ones chosen in increments 17 and 20.
