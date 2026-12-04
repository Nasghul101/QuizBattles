## ADDED Requirements

### Requirement: Effects Level Default Setting
The device cache's default settings SHALL include an effects level defaulting to Full. Existing caches without this key SHALL receive the default on load while preserving all other settings.

#### Scenario: Existing cache gains the key
- **WHEN** the app loads a cache file created before this change
- **THEN** the effects level is Full
- **AND** existing settings such as `locale` and volumes are unchanged

#### Scenario: Value survives restart
- **WHEN** the effects level is set to Reduced and the app restarts
- **THEN** the effects level is still Reduced
