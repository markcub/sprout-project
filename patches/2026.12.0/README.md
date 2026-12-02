# Sprout test build for Home Assistant Core 2026.12.0

This local test bundle combines the public Core `2026.12.0` release
(`7574142344f54a1d052918c7ecb7c5172f2a7dcb`) with the Sprout VeSync changes.
Core still pins pyvesync `3.5.1`, so the bundle reuses the RC3 library patch
(`6f9a51ed10a175630bb47632bad95f4906f18b6b`). The build helper pulls the
official Core image for the selected architecture by digest and applies both
patches to that image.

## Build the image

Copy this directory to your Linux host running Home Assistant Container
with Docker Compose. From the copied directory, verify the bundle:

```sh
sha256sum -c SHA256SUMS
```

### ARM64

This build was verified on a Raspberry Pi 5.

```sh
sudo bash ./build-sprout-image.sh
```

Use `home-assistant-sprout-local:2026.12.0-sprout` as the Compose image.

### x86-64 (amd64, unverified)

The x86-64 build and deployment are unverified. Run this on a Linux x86-64 host:

```sh
sudo bash ./build-sprout-image.sh amd64
```

Use `home-assistant-sprout-local:2026.12.0-sprout-amd64` as the Compose image.

The helper runs a smoke test on the resulting image. You can leave your
current Home Assistant container running during the build.

## Upgrade and check the Sprout

Back up the Home Assistant configuration and save the current Compose file.
Keep the previous image available. If you have a VeSync override in
`custom_components/vesync` or a pyvesync override on a mounted volume, move
it out of the active configuration before testing.

Set the `home-assistant` Compose service's image to the tag listed for your
architecture above. From the Compose directory:

```sh
sudo docker compose up -d --no-deps --pull never home-assistant
sudo docker compose ps home-assistant
sudo docker compose logs --tail 100 home-assistant
```

In Home Assistant, check the four fan speeds, Manual and Auto modes, and
night-light brightness and colour temperature. Select **Efficient** under
**Auto mode preference** and check that the room-size slider enables at
9–59 m². Compare a changed room size against the VeSync app after a poll.
Check that delayed replies do not revert acknowledged settings and that the
Sprout sensors still report. New registrations use Core's **Volatile
organic compounds** name for the VOC sensor. Restore the original Sprout
settings after testing.

## Roll back

Stop the Home Assistant service and restore the saved Compose file and
matching pre-upgrade configuration backup together. Recreate the service
with `sudo docker compose up -d --no-deps --pull never home-assistant`.

## Verification

Core VeSync tests passed (396). The patched pyvesync suite passed 840 tests
with three skips. Both patches applied cleanly to the stock release sources.

The ARM64 image built successfully on the Raspberry Pi 5 and replaced the
2026.11.3 RC3 container on 2 December 2026. The API responded, the Sprout
controls were registered and enabled, and I confirmed that the Sprout
worked as expected in physical checks. The pre-upgrade backup was verified.
A rollback of the live upgrade has yet to be exercised.
