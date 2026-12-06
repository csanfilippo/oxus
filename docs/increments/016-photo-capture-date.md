# Increment 16 — Photo search by capture date

**Status:** Planned

## Goal

Find photos by when they were taken, on a day or within a period, so a request like "photos from summer 2023" works. Each result also carries its capture date.

## Contract

To be settled in its interview.

## Out of scope

Exposure settings (increment 17), focal length (increment 18), numeric ranges (increment 19).

## Open decisions

- Which attribute holds the capture date: the EXIF date or a file date.
- How a day and a period are expressed.
- What a photo without camera data looks like once a date alone can match one, such as a screenshot: left out of the results by an explicit "image with camera data" clause, or returned without `camera` (see increment 15, "No 'unknown' camera").

## Risks

- A period is a range: the range shape chosen here should fit the numeric ranges of increment 19.
