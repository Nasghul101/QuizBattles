# burst-effect-component Specification

## Purpose
Provides a one-shot particle burst for feedback moments such as correct answers, wins and new notifications, with a replaceable particle texture and token-driven colors.

## Requirements

### Requirement: One-Shot Trigger
The burst component SHALL expose a method to play a single burst at its position, SHALL clean up or rest when finished, and SHALL be safe to trigger repeatedly.

#### Scenario: Repeated triggers
- **WHEN** the burst is triggered twice in quick succession
- **THEN** both bursts play without errors or leaked nodes

### Requirement: Token Colors and Replaceable Texture
Burst colors SHALL come from color tokens or a runtime-supplied `Color`. A texture export SHALL set the particle sprite; when unset, a built-in procedural shape SHALL be used.

#### Scenario: No texture assigned
- **WHEN** no particle texture is assigned
- **THEN** the burst still renders using the built-in shape

### Requirement: Effects Level Aware
The burst SHALL play only at Full. At Reduced and Off, triggering it SHALL do nothing and SHALL NOT error.

#### Scenario: Triggered at Reduced
- **WHEN** the level is Reduced and the burst is triggered
- **THEN** no particles are emitted

### Requirement: Mobile Budget
A single burst SHALL emit at most 64 particles and use GPU particles.

#### Scenario: Particle cap
- **WHEN** a burst plays
- **THEN** no more than 64 particles are alive at once
