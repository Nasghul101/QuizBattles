# color-tokens Specification

## Purpose
Defines how UI colors are documented, named and resolved so the whole app keeps a consistent neon palette that can be retuned in one data file without editing scenes or scripts.

## Requirements

### Requirement: Single Documented Color Source
All colors used by UI scenes, scripts and effect components SHALL be defined in `data/color_codes.json`. The file SHALL keep the existing `category_colors` and `miscellaneous` sections unchanged and SHALL add semantic sections for neon accents, glow, surfaces, text and state colors. Every token SHALL be documented by a human-readable key name, and the file's `_note` fields SHALL describe each section and the null-means-undecided convention.

#### Scenario: Existing keys keep working
- **WHEN** existing code resolves `category_colors` or `miscellaneous` entries
- **THEN** it receives the same values as before this change

#### Scenario: New tokens are documented
- **WHEN** a developer opens `data/color_codes.json`
- **THEN** each new semantic section has a `_note` explaining its purpose and each token has a descriptive key

### Requirement: Token Lookup API
The project SHALL provide a lookup that resolves a token by section and name to a `Color`, returning a caller-supplied fallback and logging a warning once when the token is missing or null. Lookups SHALL NOT re-read or re-parse the JSON file on every call.

#### Scenario: Resolve known token
- **WHEN** a component requests a defined neon accent token
- **THEN** it receives the matching `Color`

#### Scenario: Missing token falls back
- **WHEN** a component requests a token that does not exist or is null
- **THEN** the fallback color is returned
- **AND** a single warning is logged for that token

#### Scenario: Repeated lookups are cheap
- **WHEN** many components request tokens during one frame
- **THEN** the JSON file is parsed at most once for the session

### Requirement: No Hardcoded Colors
Scripts and scenes touched by this change SHALL NOT define literal color values for visual styling; they SHALL resolve colors from tokens. Pure neutral defaults on effect components' editor exports (for example `Color.WHITE` as "no tint") are permitted.

#### Scenario: Former hardcoded colors replaced
- **WHEN** the gold name highlight, the unread-notification indicator and the undefined-category fallback are rendered
- **THEN** their colors come from tokens in `color_codes.json`
