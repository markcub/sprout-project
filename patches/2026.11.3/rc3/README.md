# Sprout RC3 for Home Assistant Core 2026.11.3

This unofficial alpha bundle includes both full patches for stock Core
`2026.11.3` and pyvesync `3.5.1`. RC3 adds an **Efficient room size** slider
for the WEU Sprout, with a range of 9–59 m². The slider becomes editable
when you select **Efficient** under **Auto mode preference**. The previous
delayed-status fixes are included.

## Build on the Pi

Copy the whole bundle to a directory on the Pi and run these commands there.
The helper uses the stock ARM64 image to build a separate RC3 image. You can
leave RC2 running during the build.

```sh
sha256sum -c SHA256SUMS
sudo bash ./build-sprout-image.sh
```

## Deploy and verify

Save a copy of your current Compose file. Set the Home Assistant service
image to `home-assistant-sprout-local:2026.11.3-rc3`. From the directory
containing that file, run:

```sh
sudo docker compose up -d --no-deps --pull never home-assistant
sudo docker compose ps home-assistant
```

Keep the old VeSync override out of `custom_components`. Select Efficient
in Home Assistant, set a room size and compare the confirmed value in the
VeSync app. Restore the original preference and room size after testing.

To roll back, restore the saved Compose file and recreate the same service.
Keep the previous image available until testing is complete.

Both patches apply cleanly to their exact stock sources. The Core VeSync
suite passed 214 tests. The RC3 image was built and deployed on a Raspberry
Pi, where the maintainer checked the new control on a WEU Sprout.
No support is offered. Use at your own risk.
