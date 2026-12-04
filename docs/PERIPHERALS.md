# Peripherals

Linux support status and setup for the current hardware.

## Logitech G502 X Lightspeed (mouse)

**Fully supported** via `libratbag` (daemon, ships with Bazzite) + `piper` (Flatpak GUI, in `bazzite.flatpak`).

- Device file: `logitech-g502-x-wireless.device` in libratbag's device DB
- USB ID: `046d:c098`
- Driver: `hidpp20`

### Setup

1. Plug in the Lightspeed dongle (USB-A on the desk).
2. Launch Piper from the KDE app menu (the `org.freedesktop.Piper` Flatpak talks to host `ratbagd` over D-Bus).
3. Configure DPI stages, button bindings, polling rate, LED colors as desired.

### Notes

- G-Hub has no Linux port. Piper is the closest equivalent.
- `solaar` is a different tool — it handles *Unifying* receivers (MX Master etc.), not Lightspeed. Don't install it for the G502X.

## Logitech G533 (wireless headset)

**Works as a plain USB audio device out of the box.** For battery readout, sidetone, and notification sounds, use `headsetcontrol` — installed inside the `arch-dev` distrobox (`bazzite.distrobox.pacman`). Run it from inside the container; the USB HID interface passes through.

### Setup

1. Plug in the G533 dongle.
2. The headset shows up in PipeWire on the host immediately. Default sink/source.
3. For battery and sidetone (from inside the container):
   ```sh
   distrobox enter arch-dev   # or just open Ghostty
   headsetcontrol -b          # battery %
   headsetcontrol -s 64       # sidetone 0–128
   headsetcontrol -n 1        # notification beep
   ```

### Known limitations (per HeadsetControl compat table)

Supported features on the G533: sidetone, battery, notification sound.
**Not supported:** LED control, inactive timeout, chat mix, voice prompts, rotate-to-mute, EQ.

## SteelSeries Arctis Nova Pro Wireless

USB ID: `1038:12e0` (the base station used for this setup).

**Playback works with the built-in USB audio driver and PipeWire.** No additional
package or proprietary driver is required for normal audio. Left/right playback
was confirmed using KDE's audio settings. A mono microphone input is also
detected, but the Blue Yeti is the preferred microphone; the headset microphone
is not part of this setup.

### Setup

1. Connect the base station to the PC using a USB data cable. On the Xbox model,
   use the regular USB port, not the dedicated Xbox port.
2. Select the matching USB input on the base station, and power on the headset
   using its main power button (Bluetooth power alone is separate).
3. In the desktop audio settings, choose **Arctis Nova Pro Wireless Analog
   Stereo** as the output. The tested profile is **Analog Stereo Output + Mono
   Input**. Start at a moderate volume and use the left/right speaker test.
4. Keep **Yeti Stereo Microphone** selected as the default input. Use the Nova
   Pro for output only; no headset-microphone test or configuration is needed.

On Hyprland, the managed Waybar volume indicator opens `pavucontrol` for output
selection. PipeWire's `wpctl status` also lists the headset. Numeric node IDs
change across sessions, so do not save a numeric ID in dotfiles.

### Optional battery, sidetone and EQ controls

`headsetcontrol` is already declared in the shared Arch package list. On Bazzite
it runs inside `arch-dev`; on CachyOS it is installed natively.

```sh
# Bazzite
distrobox enter arch-dev -- headsetcontrol -d 1038:12e0 -b
# CachyOS
headsetcontrol -d 1038:12e0 -b
```

The tool detects battery, sidetone, lights, inactive time and EQ capabilities.
Host HID access is enabled by a device-specific udev rule managed by
`run_onchange_after_setup-headset-permissions.sh.tmpl`. It grants the active
local desktop session access only to `1038:12e0`. The setup script asks for sudo
when the rule needs installing; subsequent applies skip it if unchanged.

Run the tool as the desktop user inside the container, not as container root.
Battery queries succeed, but readings have varied, so compare them with the
base display. This model's battery protocol uses a coarse 0–8 charge scale; a
displayed percentage is not a precise measurement. The tool can set four
built-in presets (`-p 0` through `-p 3`) or a custom ten-band curve, but cannot
read back this model's existing EQ. The neutral ten-band curve was applied
successfully as a baseline. No EQ setting is applied automatically by dotfiles.

```sh
# Neutral custom ten-band curve, only when you want to change the current tuning:
distrobox enter arch-dev -- headsetcontrol -d 1038:12e0 -e 0,0,0,0,0,0,0,0,0,0
```

Rules installed only inside a container do not grant host access. These
dotfiles use a device-specific `uaccess` rule instead of broad `input` group
membership. No audio-processing preset or headset EQ setting is applied by the
dotfiles.

References: [HeadsetControl](https://github.com/Sapd/HeadsetControl),
[base-station connections](https://support.steelseries.com/hc/en-us/articles/6425574353933-What-are-the-connection-differences-between-Arctis-Nova-Pro-Wireless-models).

## Logitech C922 Pro Stream (webcam)

**Plug and play.** The Linux kernel's `uvcvideo` driver supports all UVC webcams including the C922. No setup.

### Verify

```sh
ls /dev/video*             # should show /dev/video0 and /dev/video1
v4l2-ctl --list-devices    # named listing (from v4l-utils)
```

Tools for controls / testing live in the container if needed:

```sh
distrobox enter arch-dev -- sudo pacman -S v4l-utils guvcview
```

OBS and Discord (Flatpak) pick it up automatically — Flatpak permissions for camera access are granted by default for both.

## Blue Yeti (USB microphone)

**Plug and play.** USB Audio Class device — handled by the kernel's generic USB audio driver. PipeWire recognizes it as a stereo input source.

### Verify

```sh
pactl list sources short | grep -i yeti
```

Set as default in `pavucontrol` if needed. No extra packages required.

### Gain / pattern / mute

All controlled via the hardware knobs on the Yeti itself. No Linux software needed (and Blue's Sherpa app is Windows/Mac only — not a loss).

## Udev permissions for optional device controls

A permission error from HeadsetControl concerns USB HID controls, not audio
playback. Check the exact USB ID and install the upstream device-specific udev
rule on the host if those controls are needed. A rule using `TAG+="uaccess"`
grants access to the active local desktop session. Reconnect the device after
reloading rules. Avoid adding the user to the broad `input` group as a default
fix. Bazzite container package rules do not apply to host devices.
