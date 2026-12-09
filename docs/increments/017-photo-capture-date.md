# Increment 17 — Photo search by capture date

**Status:** Planned, contract settled (2026-12-08).

## Goal

Find photos by when they were taken, on a day or within a period, so a request like "photos from summer 2023" works. Each result also carries its capture date.

## Contract

- `search_photos` gains two optional string arguments, `taken_from` and `taken_to`, each a date as `YYYY-MM-DD`.
- Both are inclusive and refer to the date on the camera's clock: `taken_from` matches photos taken from the start of that day, `taken_to` up to its end. A single day is the same date in both; one alone leaves the period open on the other side.
- They are combined with `camera` and `lens` with AND. At least one of `camera`, `lens`, `taken_from` and `taken_to` is required.
- A photo is an image with camera data: a make, a model or a lens indexed. A search by date alone leaves out screenshots and other images without them.
- Each photo gains `takenAt`, the camera's clock time without a time zone, e.g. `2019-07-18T19:58:45`; left out when Spotlight does not have it.
- A blank or non-string date, a date not written as `YYYY-MM-DD`, a day that does not exist (`2023-02-30`), and `taken_from` after `taken_to` are error results. A rejected argument probes no folder (increment 16).
- The tool description says that photos can also be found by capture date, the format of both arguments, that both are inclusive and either can be omitted, and that at least one of the four criteria is required.
- `limit`, `truncated`, `unreadableFolders`, `search` and `spotlight_query` are unchanged.

## Out of scope

Exposure settings (increment 18), focal length (increment 19), numeric ranges (increment 20), location (increment 21). Time of day in the criteria, time zones, sorting by date, named periods such as seasons (the client model turns them into dates).

## Design

Measured on 2026-12-08 on the user's Mac, in the Europe/Rome time zone, over 9,533 images with a camera model:

- **The capture date is `kMDItemContentCreationDate`:** it holds EXIF `DateTimeOriginal`, and every one of the images has it. It differs from `kMDItemFSCreationDate` on 3,015 of them.
- **The camera's clock time is read in the Mac's time zone,** daylight saving included. EXIF `OffsetTimeOriginal` is ignored: an iPhone X shot at 13:17:30 with offset `+05:00` is indexed as 12:17:30 UTC.
- **A date literal without a zone is local time:** `$time.iso(2022-12-08T13:00:00)` matches that shot, and `$time.iso(2022-12-08T13:00:00Z)` is one hour later and does not.
- **A bare date is midnight:** `>= $time.iso(2022-12-08) && <= $time.iso(2022-12-08)` matches nothing, so an inclusive end is "before the next day".
- **Without `DateTimeOriginal` the date falls back to the file's:** seen on 4 images (Epson XP-300 scans and two action cameras), where it equals `kMDItemFSCreationDate`.
- **Camera data excludes the right files:** 63,720 images have a content date and no camera model. No movie has a camera make or model indexed.

## Decisions

- **`taken_from` and `taken_to`** (2026-12-08): one shape covers a day, a period and an open-ended search. Rejected: one `taken` argument with several formats, and a separate `taken_on` for a single day.
- **Images without camera data are left out** (2026-12-08): it keeps increment 15's definition of a photo, now stated by the query rather than implied by the criteria. Rejected: returning them without `camera`.
- **`takenAt` is the clock time without a zone** (2026-12-08): the camera's offset is not indexed, so adding the Mac's would be wrong for photos shot elsewhere. Rejected: a date only, which loses the time of day.
- **Attribute values cross the `Spotlight` port as an enum, text or date** (2026-12-08): the values are strings today, so the adapter would drop `kMDItemContentCreationDate`, which is a date. The adapter picks the case from the type Spotlight returns and still knows no photo attribute. Rejected: formatting dates as strings in the adapter, which moves the format of `takenAt` out of `OxusServer`; `any Sendable` values, where a wrong cast silently yields nothing; a `captureDate` property on `SpotlightItem`, which would teach the port about photos.
- **The time zone for `takenAt` is read from the system** (2026-12-09): it must be the Mac's own, the one Spotlight assumed when it indexed the file, so `makeOxusServer` gains no parameter. Rejected: passing it in, as `home` is, which offers a choice that does not exist outside tests.
- **`OxusServer` reads attributes through typed keys** (2026-12-09): `AttributeKey<Value>` ties an attribute to its type, so reading an item needs no cast at the call site. A key whose type differs from what Spotlight returns yields nothing, which the compiler cannot catch. Rejected: one accessor per type on `SpotlightItem`.

## Open decisions

None.

## Test list

[`017-photo-capture-date.test-list.txt`](017-photo-capture-date.test-list.txt)

## Risks

- **A changed time zone shifts the match.** Dates are indexed in the zone the Mac was in when the file was imported; if it is in another one at search time, photos near midnight can fall on the neighbouring day and `takenAt` moves by the difference. Whether re-indexing changes them is not checked.
- **Some capture dates are file dates.** A photo without `DateTimeOriginal` matches on its file's date, and Spotlight does not tell which it is.
- **A wrong camera clock is indistinguishable** from a right one.
- A period is a range: increment 20 has to decide whether its ranges follow the `_from`/`_to` inclusive shape.
