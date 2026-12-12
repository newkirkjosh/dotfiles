# CachyOS workstation

## Before replacing the existing installation

Back up and verify a restore of Documents, projects (including unpushed commits),
local secrets, game saves without cloud sync, and any local app data you need.
Dotfiles do not back up those files. Record disk layouts and mount points before
using the OS installer. Preserve access to 1Password and its recovery material.

Use the CachyOS installer for disks, bootloader, graphics drivers and your initial
desktop. These dotfiles do not repartition, configure boot, replace GPU drivers,
or create a recovery/snapshot policy. Check snapshots separately for the chosen
filesystem and bootloader using the CachyOS documentation.

## Bootstrap

Run the bootstrap from the README as your regular user. It fetches the published
branch. To test unpublished edits, use `chezmoi --source /path/to/checkout init`
followed by `chezmoi --source /path/to/checkout apply` instead.

The CachyOS path uses pacman for bootstrap tools, then installs shared development
CLIs natively, mise runtimes, Ghostty, Android Studio, native 1Password, gaming
meta-packages and the existing Flatpak list. The native package step installs paru
for AUR packages. Package operations are interactive; download the bootstrap and run the file
from a terminal, as shown in the README. Do not pipe it to bash. Review AUR
build files. If an AUR build fails, the apply stops before later setup; resolve
the package error and rerun `chezmoi apply`. Earlier package installs are kept.
No Homebrew or arch-dev container is created on CachyOS.

The Hyprland prompt controls packages and managed desktop files. Answer no to
keep the initial desktop configuration. Change `hyprland` in chezmoi's local
`[data]` and reapply to opt in later. Disabling it stops managing those files;
it does not uninstall packages or erase existing configs.

The optional Konsole sun-theme timer is skipped until its local location file
exists. To enable it later after configuring Konsole, run:

```sh
systemctl --user daemon-reload
systemctl --user enable --now konsole-theme-auto.timer
```

Docker and Compose are installed as development tools. The bootstrap does not
enable the daemon or grant Docker group membership. Decide service activation
and permissions separately if you need native Docker.

Sign in to 1Password, enable its SSH agent, and rerun `chezmoi apply` so private
Go tools can be fetched. If the first apply skipped private skill catalogs,
retry their installer explicitly (a successful skip is remembered by chezmoi):

```sh
chezmoi execute-template --file "$(chezmoi source-path)/.chezmoiscripts/run_onchange_after_install-skills.sh.tmpl" | bash
```

Configure the rclone `gdrive` remote before
expecting the existing backup timer to succeed. Android Studio still needs its
first-run SDK setup, licenses, emulator images and device permissions. Log out
and select Hyprland in the existing login manager, or run `start-hyprland` from
a TTY if supplied by the installed Hyprland version. The login manager is not
replaced or enabled by these dotfiles.

## Restoring state from the old installation

Homes move from `/var/home/$USER` to `/home/$USER`. Restore the old home into
`/home/$USER` with the same username. On every apply,
`run_after_setup-home-path-compat.sh.tmpl` links `/var/home` to `/home` (one
sudo prompt, the first time), so absolute paths in restored git worktrees and
T3 Code projects keep resolving. It also links each restored
`~/.claude/projects/-var-home-*` directory to its `-home-*` name, so Claude Code
finds existing memory and history. Restore `~/.claude` before starting Claude
sessions, then rerun `chezmoi apply`. A `-home-*` directory that already exists
is reported for manual merging, not overwritten.

Local branches that exist on no remote can be kept in the remote repository
under a non-branch namespace before the wipe, which runs no CI and opens no PR:

```sh
git push origin refs/heads/<branch>:refs/backup/<date>/<branch>
# on the new install:
git fetch origin 'refs/backup/<date>/*:refs/remotes/backup/*'
```

Use `git bundle create <file> --all` for a repository without a private remote.

Cooling and lighting are native packages: `liquidctl` and `openrgb` install
their udev rules, and `coolercontrol` is installed but not enabled. The managed
`openrgb-server.service` user unit starts the OpenRGB SDK server used by the
lighting daemon. Enable `coolercontrold` yourself only if you set up curves in
CoolerControl.

## Hyprland defaults

The managed config targets Hyprland 0.57+ and uses `hyprland.lua`. Run
`bash test/hyprland-config.sh` from this checkout on the new host to verify it
with the installed compositor without launching a desktop.


Super+Return opens Ghostty with zsh; Super+D launches applications; Super+E opens
Dolphin; Super+Q closes a window; Super+F toggles fullscreen; Super+V toggles
floating. Super+1 through 9 selects workspaces; add Shift to move a window.
Super+L locks, Super+Shift+E exits, and Print copies a selected screenshot.
Waybar, notifications, a policy agent, network tray and idle locking start with
the session. Edit `~/.config/hypr/local.lua` for monitor layout, scaling, input
and VRR. That file is created once and user changes are preserved.

## Verification on the new installation

- Run `chezmoi apply` twice and confirm no unexpected repeated provisioning.
- Open Ghostty: verify zsh, mise runtimes, Git signing and 1Password SSH access.
- Open Android Studio and verify SDK/KVM access and one project build.
- Check the actual monitors, refresh rates, scaling, VRR and suspend/resume.
- Test lock/unlock, network tray, audio, notifications, screenshot clipboard,
  browser/Discord screen sharing and file picker in Hyprland.
- Launch Steam and one representative game; verify controller, audio and overlay.
- Verify peripheral access, game-library mounts and snapshot recovery separately.

Source/template checks cannot establish these hardware and session results.

References: [gaming](https://wiki.cachyos.org/configuration/gaming/),
[desktop choices](https://wiki.cachyos.org/installation/desktop_environments/),
[Hyprland documentation](https://wiki.hypr.land/).
