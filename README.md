# Levoit Sprout support for Home Assistant

This project develops and tests support for the Levoit Sprout air purifier
(`LAP-B851S-WEU`) in Home Assistant's VeSync integration. Device commands and
status parsing live in [pyvesync](https://github.com/markcub/pyvesync/tree/sprout-device-support).
Entities and controls live in [Home Assistant Core](https://github.com/markcub/core/tree/sprout-entities).
This repository brings together the project plan and test results.

## Alpha status

The project and its patches are in alpha. No support is offered. Use the
patches at your own risk. We’ll update the stability status here as testing
continues over the next few months.

## Maintainer and development approach

I’m a software engineer with 30 years of experience developing enterprise-scale
applications. I’m developing Sprout support with assistance from an AI language
model and apply rigorous human oversight to the work. I review the changes
and test the code daily on my own Levoit Sprout air purifier.

## Goals

- Support four manual speeds, Manual and Auto modes, and Auto preferences.
- Expose the tunable night light, air-quality readings, temperature, humidity,
  and filter life.
- Keep acknowledged changes visible through stale VeSync replies until a poll
  confirms them or the confirmation window expires.

## Release testing plan

Test through at least **28 February 2027**. The initial baselines are Core
`2026.11.1` through `2026.11.3` and the existing `2026.12.0.dev0` development
checkout. Starting with Core `2026.12.0`, use stable public release baselines.
Track public pyvesync releases and record the exact Core and pyvesync pair
used for each run. Consider separate upstream pull requests from March 2027
once the changes are stable and sufficiently tested.

For each release pair:

1. Run the pyvesync suite and Core's VeSync integration tests.
2. Verify the patches against the tagged stock sources and rehearse upgrading
   a previously patched installation. Check for leftover custom integration
   overrides or packages and verify the rollback path.
3. Test the Sprout controls and sensor readings on hardware. Compare command
   acknowledgements, VeSync polls, and the state shown in Home Assistant.
4. Record the source tags, results, and any outstanding checks. Publish the
   tested patches together with setup, verification, and rollback instructions.

## Core 2026.12.2

On 11 December 2026, I upgraded my Raspberry Pi 5 from the patched Core
`2026.12.0` container to the patched Core `2026.12.2` security release. The
ARM64 image passed its smoke test on the Pi, the dashboard responded, and
the live API reported `2026.12.2`. I verified the configuration and Compose
backup before switching images. Physical Sprout controls and sensor readings
still need a live check.

Core's VeSync suite passed **396 tests**. The patched pyvesync suite passed
**840 tests**, with **3 skipped**. Both patches applied cleanly to the stock
sources. The bundle uses Core `2026.12.2` (`9bb855bb1b`) with the local Sprout
merge (`6c12e539d21`) and the RC3 patch for pyvesync `3.5.1` (`6f9a51ed10a`).

[2026.12.2 patch bundle and installation instructions](patches/2026.12.2/README.md)

## Core 2026.12.0

On 2 December 2026, I upgraded my Raspberry Pi 5 from the 2026.11.3 RC3
container to the patched Home Assistant Core `2026.12.0` build. I tested
the Sprout on the live installation and confirmed that it worked as
expected. The upgrade uses Core's built-in VeSync integration and retains
RC3's delayed-status handling and **Efficient room size** control.

Core's VeSync suite passed **396 tests**. The patched pyvesync suite passed
**840 tests**, with **3 skipped**. Both patches applied cleanly to the stock
sources and built successfully on the Pi. I verified a fresh configuration
and Compose backup before the upgrade and kept the RC3 image for rollback.

The bundle is based on Core `2026.12.0` (`7574142344f`). It uses the local Core
port at `e4b90605abd` and reuses the RC3 patch for pyvesync `3.5.1`
(`6f9a51ed10a`). The bundle includes the verified ARM64 build path and an
unverified x86-64 build option.

[2026.12.0 patch bundle and installation instructions](patches/2026.12.0/README.md)

## RC3 — Efficient room size

RC3 adds an **Efficient room size** slider for the WEU Sprout on Home Assistant
Core `2026.11.3` with patched pyvesync `3.5.1`. Select **Efficient** under
**Auto mode preference** to enable the slider. It matches the VeSync app's
range of **9–59 m²** in 1 m² steps. RC3 also includes the RC2 delayed-status fix.

The Core VeSync suite passed **214 tests**, including immediate slider
availability, unit conversion, and stale polling replies. Both patches apply
cleanly to their stock sources. I deployed RC3 on my Raspberry Pi and checked
that the new control worked on my Sprout.

[RC3 patch bundle and installation instructions](patches/2026.11.3/rc3/README.md)

Tested source: [Core RC3](https://github.com/markcub/core/tree/sprout-2026.11.3-rc3)
and [pyvesync RC3](https://github.com/markcub/pyvesync/tree/sprout-3.5.1-rc3).

## Screenshots

These screenshots show the WEU Sprout in my Home Assistant installation. The
device page brings together the purifier, its night light, and its air-quality
readings. Select a control or sensor to see more detail.

### Device and controls

The device information card identifies the `LAP-B851S-WEU` and its firmware.

<img src="docs/screenshots/sprout-device-info.png" alt="Device information card showing model LAP-B851S-WEU and firmware 2.0.07" width="320">

The Controls card provides separate power toggles for the purifier and night light.

<img src="docs/screenshots/sprout-controls.png" alt="Separate purifier and night-light power toggles" width="320">

Open the purifier control to choose a manual fan speed. The screenshot shows
speed 3 of 4, displayed as 75%.

<img src="docs/screenshots/sprout-air-purifier.png" alt="Purifier speed control with manual speed 3 selected" width="320">

Open **Night light** to adjust brightness and colour temperature. The screenshot
shows the lamp at 78% brightness.

<img src="docs/screenshots/sprout-night-light.png" alt="Night-light brightness and colour temperature controls" width="320">

### Configuration

The Configuration card contains the Auto preference, child lock, display
toggle, and room-size slider. **Default** is selected here. Choosing
**Efficient** enables the **Efficient room size** slider.

<img src="docs/screenshots/sprout-configuration.png" alt="Configuration card with Default selected and the Efficient room-size slider unavailable" width="340">

### Sensor readings and history

The Sensors card shows air quality, carbon dioxide, humidity, particulate
matter, temperature, and TVOC.

<img src="docs/screenshots/sprout-sensors.png" alt="Sprout sensor readings in Home Assistant" width="340">

Open a sensor to see its history. This example shows the TVOC trend in
five-minute aggregates.

<img src="docs/screenshots/sprout-tvoc-chart.png" alt="TVOC history chart with five-minute aggregates" width="440">

## RC2 — Delayed status updates

| Component | Tested source |
| --- | --- |
| Core `2026.11.3` | [`sprout-2026.11.3-rc2`](https://github.com/markcub/core/tree/sprout-2026.11.3-rc2) |
| pyvesync `3.5.1` | [`sprout-3.5.1-rc2`](https://github.com/markcub/pyvesync/tree/sprout-3.5.1-rc2) |

The RC2 source pair passed 213 Core VeSync tests and 840 pyvesync tests, with
three pyvesync tests skipped. Both patches were verified against the stock
sources. An isolated restore and upgrade rehearsal was completed with RC1.
RC2 was then verified on hardware. Home Assistant held the requested fan
mode, speed, night-light power, and Auto preference through stale replies.
An independent physical fan off/on cycle remains unverified.

These are unofficial patches. Back up your installation and verify that
you can restore it before deploying a patched build.
