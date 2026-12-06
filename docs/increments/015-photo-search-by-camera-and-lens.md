# Increment 15 — Photo search by camera and lens

**Status:** Done (2026-12-06), released in 0.5.0.

## Goal

Find photos by the camera and the lens that took them, for any brand, so a request like "which shots did I take with the XF16-80?" works without Spotlight syntax. It is the first slice of a photography-oriented search; increments 17–20 add capture date, exposure settings, focal length and numeric ranges.

## Contract

- A new tool, `search_photos`, separate from `search`, with two optional string arguments: `camera` and `lens`, plus `limit`.
- `camera` matches photos whose make, model, or make and model joined by a space contain it, ignoring case: `fujifilm`, `x-t4` and `fujifilm x-t4` all match a photo with make `FUJIFILM` and model `X-T4`.
- `lens` matches photos whose lens model contains it, ignoring case: `xf16-80` matches `XF16-80mmF4 R OIS WR`.
- `camera` and `lens` are combined with AND.
- A photo is an image with camera data. In this slice the criteria imply it: only an image with a camera or lens indexed can match one.
- A successful result is `{"photos": [...], "truncated": ...}` in structured content and in one JSON text block. Each photo is `{"path", "camera": {"make", "model"}, "lens"}`; a value Spotlight does not have is left out (e.g. `lens` on an iPhone shot).
- Each matching file is its own photo: a RAW+JPEG pair returns two photos.
- Same conventions as `search`: `limit` (default 25, maximum 100, same errors), `truncated`, at least one criterion required, and a blank or non-string criterion is an error result.
- The tool description says what the tool does, as `search`'s does: it finds photos by camera and lens, `camera` matches make, model, or both joined, `lens` matches the lens model, both ignoring case; at least one is required and both must match when given; it returns at most 100 photos. It also warns that photos whose metadata Spotlight has not indexed, such as cloud placeholders that were never downloaded, cannot be found.
- `search` and `spotlight_query` are unchanged.

## Out of scope

Capture date (increment 17), exposure settings (increment 18), focal length (increment 19), numeric ranges (increment 20), location (increment 21). `unreadableFolders` for unreadable protected folders: increment 16. `folder` and `name_contains`: a later increment. Star ratings, merging RAW+JPEG pairs, counting photos without indexed metadata.

## Design

Spotlight attributes measured on 2026-12-04 on the user's Mac with `mdfind` and `mdls`:

- **Photo metadata is standard EXIF, the same for every brand:** `kMDItemAcquisitionMake`, `kMDItemAcquisitionModel`, `kMDItemLensModel`, `kMDItemFNumber`, `kMDItemExposureTimeSeconds`, `kMDItemISOSpeed`, `kMDItemFocalLength`, `kMDItemFocalLength35mm`, `kMDItemExposureProgram`, `kMDItemMeteringMode`, `kMDItemWhiteBalance`, `kMDItemFlashOnOff`, `kMDItemPixelWidth`, `kMDItemPixelHeight`, `kMDItemOrientation`. 1,904 indexed images carry exposure data, from 8 camera models (Fujifilm X-T4, Canon EOS 1100D, several iPhones, a Samsung SM-G998B).
- **Photo formats form a hierarchy:** RAW files of any brand descend from `public.camera-raw-image`, and every image from `public.image`, on `kMDItemContentTypeTree`; an X-T4 RAF is `com.fuji.raw-image` under both.
- **Brand-specific settings are not indexed:** Fujifilm's film simulation, dynamic range and grain live in the maker notes, which Spotlight does not expose.
- **Lens implies camera:** no indexed image has a lens model without a camera model.
- **Spotlight cannot match make and model joined** (checked on 2026-12-04): its query syntax has no concatenation (`kMDItemAcquisitionMake + " " + kMDItemAcquisitionModel == ...` fails to parse), no single attribute holds both (`kMDItemCreator` is `Digital Camera X-T4 Ver2.00`), and `* == "*fujifilm x-t4*"c` over every attribute finds nothing. Splitting the text on spaces and requiring each word in make or model finds all 1,360 X-T4 shots for `fujifilm x-t4`, and the 30 iPhone X shots for `apple iphone x`, but it also matches the words in any order (`x-t4 fujifilm`).
- **Spotlight can match make and model at the join** (checked on 2026-12-06, when 1,098 shots had model `X-T4`): `kMDItemAcquisitionMake == "*fujifilm"c && kMDItemAcquisitionModel == "x-t4*"c` finds all 1,098, `"*ujifilm"` with `"x-t*"` also finds all 1,098, and `"*apple"` with `"iphone x*"` finds the 30 iPhone X shots, while the wrong space (`"*fujifilm x"` with `"t4*"`) and the reversed order (`"*x-t4"` with `"fujifilm*"`) find none. The make is stored as `FUJIFILM`, with no trailing padding, so the make can be matched by how it ends.
- **Some models repeat the make:** `Canon`/`Canon EOS 1100D`, `HP`/`HP Scanjet G3010`, so `canon eos 1100d` matches the model alone, while `FUJIFILM`/`X-T4`, `Apple`/`iPhone X` and `samsung`/`SM-G998B` need the joined form.
- **Phones may have no lens model:** the iPhone 12 mini shots have make `Apple` and a model, but no `kMDItemLensModel`.

## Decisions

- **A separate tool, not new arguments on `search`** (2026-12-04): MCP fixes `outputSchema` per tool, and photo results carry metadata that `search` results do not; the tool's name and description tell the model when to use it, and the caveat about photos without indexed metadata belongs only there.
- **Results carry metadata, not paths only** (2026-12-04), so the model can describe and compare the shots.
- **Five slices** (2026-12-04): camera and lens (15), capture date (16), exposure settings (17), focal length (18), numeric ranges (19). Each slice adds its criteria and the matching metadata to the results. The MCP bundle moved from 15 to 20.
- **Name `search_photos`** (2026-12-04): verb first, like `search`.
- **Contains, ignoring case** (2026-12-04), as `name_contains`: models cannot know the stored strings verbatim.
- **One `camera` argument over make and model, joined form included** (2026-12-04): users say "Fujifilm X-T4", which neither attribute holds alone.
- **`camera` matches the joined form at the join** (2026-12-06): `camera` matches when the make contains it, or the model contains it, or, for some space in it, the text before that space ends the make and the text after it starts the model. Each space adds one clause, joined with OR: `fujifilm x-t4` adds make ending in `fujifilm` and model starting with `x-t4`. This is exactly "make and model joined by a space contain it": text found in `make + " " + model` sits in the make, in the model, or across the space. A split at a space inside the make or the model matches nothing, so makes and models with spaces of their own are no problem. The reasoning holds for any attributes joined by a separator, but `camera` is the only criterion that joins attributes, so the rule stays in `camera` until a second one does. Rejected: splitting the text into words, which matches words in any order and far apart (see Design); filtering the joined form in `OxusServer` after the query, which breaks `limit` and `truncated`; dropping the joined form, which reverses the decision above. Cost: one clause for each space, and two spaces between make and model match nothing, as literal matching implies.
- **Photo means image with camera data, not RAW only** (2026-12-04): RAW only would add a clause and drop 1,102 of the 1,360 X-T4 shots, which are JPEGs, and every phone shot. The definition becomes explicit in increment 17, where a date alone would also match screenshots.
- **No shared filters in this slice** (2026-12-04): `folder` and `name_contains` would widen the scope; they are another increment, and `unreadableFolders` comes with `folder`.
- **Nested `camera` object** (2026-12-04), grouping what the `camera` argument matches; absent values are left out, as `unreadableFolders` is.
- **Attributes cross the `Spotlight` port by name** (2026-12-06): the port returns each match with the `kMDItem` attributes asked for, and `OxusServer` turns them into a photo. `OxusServer` already writes `kMDItem` names in queries, and leaving out a value Spotlight does not have stays testable with `SpySpotlight`; the cost is that values are untyped until `OxusServer` reads them.
- **No "unknown" camera** (2026-12-06): Spotlight only tells that an attribute is absent, never why, so oxus leaves out what it does not have and invents no "unknown" value. A make alone or a model alone is kept in `camera`. No result in this slice can lack both: a `camera` search matches make or model, and a lens implies a camera model. Increment 17 decides what a photo without camera data looks like.
- **`search` takes the attribute names to fetch** (2026-12-06): `search(query:limit:folder:attributes:)`, so the adapter knows no photo attribute and `search` and `spotlight_query` ask for none.
- **The adapter test is generic, on `Finder.app`** (2026-12-06): no always-indexed system file carries camera data, so `MacOSAdaptersTests` checks that real Spotlight returns the attributes asked for and leaves out one an item lacks; the photo mapping is covered by `OxusServerTests` and the acceptance test.
- **The description warns about missing metadata** (2026-12-04), as `search` does for unindexed folders, rather than counting what was missed.
- **The description says what the tool does** (2026-12-06), as `search`'s does: client models choose a tool by its description, and a description with only the warning gives them no reason to pick `search_photos`.
- **RAW+JPEG pairs stay two photos** (2026-12-04).

## Open decisions

None.

## Test list

[`015-photo-search-by-camera-and-lens.test-list.txt`](015-photo-search-by-camera-and-lens.test-list.txt)

## Risks

- **A photo without indexed metadata is indistinguishable from a non-match.** Of 4,576 indexed RAF files only 258 carry EXIF: about 4,000 are OneDrive placeholders (`compressed,dataless`), so the importer never read their content, and 281 local files on an external volume also lack it, for an unknown reason. 22,748 camera RAW files are indexed in all.
- **No always-indexed system file carries camera data:** nothing under `/System`, `/Library` or `/Applications` has a make, model or lens indexed (checked on 2026-12-04), so adapter and acceptance tests cannot rely on a system photo as they rely on `Finder.app`. Folders such as `/private/tmp` are not indexed (increment 5), so a photo written there at test time is not found either.
- **Make and model text is not standardised:** each manufacturer writes its own strings (`FUJIFILM`/`X-T4`, `Canon EOS 1100D`, `SM-G998B`).
- **Protected folders drop photos silently:** without access to `~/Downloads`, `~/Documents` or `~/Desktop`, their photos are missing with no `unreadableFolders`. `search_photos` never opens a protected folder, so macOS never asks for access either, and a client where macOS judges oxus itself, such as Claude Desktop, gets no photos from those folders and no way to grant access through the tool (found on 2026-12-06, after 0.5.0). Increment 16 fixes both.
- **`kMDItemAperture` is not the f-number:** it holds the APEX value (8.6 for f/20).
