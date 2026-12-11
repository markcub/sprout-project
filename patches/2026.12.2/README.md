# Sprout test build for Home Assistant Core 2026.12.2

This local test bundle combines the public Core `2026.12.2` release
(`9bb855bb1b7c3ac0427c71e3f6a77af9b6a27dcd`) with the Sprout VeSync changes.
The local merge is `6c12e539d2197dd4574de0bbab16cdee99df8d0f` on
`sprout-2026.12.2`. Core still pins pyvesync `3.5.1`, so the bundle reuses the RC3 library patch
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

Use this build on the Raspberry Pi 5.

```sh
sudo bash ./build-sprout-image.sh
```

Use `home-assistant-sprout-local:2026.12.2-sprout` as the Compose image.

### x86-64 (amd64, unverified)

The x86-64 build and deployment are unverified. Run this on a Linux x86-64 host:

```sh
sudo bash ./build-sprout-image.sh amd64
```

Use `home-assistant-sprout-local:2026.12.2-sprout-amd64` as the Compose image.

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

To remove the Sprout patch while staying on 2026.12.2, first pull the
[official 2026.12.2 image](https://github.com/home-assistant/core/releases/tag/2026.12.2)
with `sudo docker pull ghcr.io/home-assistant/home-assistant:2026.12.2`.
Set the Compose service image to `ghcr.io/home-assistant/home-assistant:2026.12.2`
and recreate it with the Compose command above.

For a full rollback to the previous release, stop Home Assistant and
restore the saved Compose file and matching pre-upgrade configuration
backup together before recreating the service.

## Verification

- Both patches applied to the stock Core 2026.12.2 source and published
  pyvesync 3.5.1 package. The bundled English translation matches the
  regenerated translation.
- Core VeSync passed 396 tests. The patched pyvesync suite passed 840 tests
  with three skips. VeSync passed Hassfest validation.
- The ARM64 and amd64 digests match the official 2026.12.2 registry
  manifest. Docker build, deployment, physical Sprout checks, and rollback
  are pending for this release.
