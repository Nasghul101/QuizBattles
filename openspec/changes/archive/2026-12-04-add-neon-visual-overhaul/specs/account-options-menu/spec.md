## ADDED Requirements

### Requirement: Effects Level Option
`OptionsPopUp` SHALL provide an Effects Level control offering Full, Reduced and Off, SHALL show the currently stored level when the screen loads, and SHALL apply a selection immediately and persist it in `LocalCache` settings without any user database write. Its labels SHALL be localized in English, German and Traditional Chinese.

#### Scenario: Control reflects stored level
- **WHEN** the account management screen loads while the stored level is Reduced
- **THEN** the Effects Level control shows Reduced

#### Scenario: Selection applies immediately
- **WHEN** the player selects Off
- **THEN** visible effects stop immediately
- **AND** `LocalCache` setting for the effects level equals Off
- **AND** no user database write occurs

## MODIFIED Requirements

### Requirement: Revert Options to Defaults
`RevertChangesButton` SHALL reset all UI options to their defaults. For language, the stored `locale` is cleared and the active locale is re-resolved from the device OS locale (falling back to `en`); the dropdown SHALL update to match. For effects level, the stored level is reset to Full and the Effects Level control SHALL update to match.

#### Scenario: Revert language to system language
- **WHEN** the player has chosen `de`, the device language is `en`, and the player presses `RevertChangesButton`
- **THEN** the stored `locale` setting is empty
- **AND** the active locale is `en` and UI text updates immediately
- **AND** `LanguageOptions` shows "English"

#### Scenario: Unsupported system language
- **WHEN** the device language is not supported and the player presses `RevertChangesButton`
- **THEN** the active locale is `en`

#### Scenario: Revert effects level
- **WHEN** the player has chosen Off and presses `RevertChangesButton`
- **THEN** the effects level is Full
- **AND** the Effects Level control shows Full
