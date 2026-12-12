#!/usr/bin/env python3
"""Render distro branches without applying files or installing packages."""
import json
import os
import tempfile
from pathlib import Path
import shlex
import subprocess

repo = Path(__file__).resolve().parents[1]

def render(path, distro, hyprland=False):
    override = {"chezmoi": {"osRelease": {"id": distro}}, "hyprland": hyprland}
    return subprocess.check_output([
        "chezmoi", "--source", str(repo), "--override-data", json.dumps(override),
        "execute-template", "--file", str(repo / path),
    ], text=True)

for distro in ("bazzite", "fedora", "cachyos"):
    for hyprland in (False, True):
        for path in (repo / ".chezmoiscripts").glob("*.sh.tmpl"):
            rendered = render(path.relative_to(repo), distro, hyprland)
            subprocess.run(["bash", "-n"], input=rendered, text=True, check=True)
        native = render(".chezmoiscripts/run_onchange_after_00-install-cachyos-packages.sh.tmpl", distro, hyprland)
        container = render(".chezmoiscripts/run_onchange_after_00-setup-distrobox.sh.tmpl", distro, hyprland)
        ignore = render(".chezmoiignore", distro, hyprland)
        if distro == "cachyos":
            assert "pacman -Syu" in native and '"mise"' in native and '"paru"' in native
            assert '"cachyos-gaming-meta"' in native and '"1password"' in native
            assert ('"hyprland"' in native) == hyprland
            assert "distrobox create" not in container
            assert ('command = /usr/bin/zsh' in render("dot_config/ghostty/config.tmpl", distro, hyprland))
            assert "flatpak install" in render(".chezmoiscripts/run_onchange_after_install-flatpak-packages.sh.tmpl", distro, hyprland)
            assert "distrobox enter" not in render(".chezmoiscripts/run_onchange_after_install-curl-installers.sh.tmpl", distro, hyprland)
        else:
            assert "pacman -Syu" not in native
            assert "distrobox create" in container
        assert (".config/hypr/**" not in ignore) == (distro == "cachyos" and hyprland)
print("PASS: all scripts parse for Bazzite/Fedora/CachyOS, with Hyprland on/off; provisioning and desktop isolation checked")

# Exercise the rendered native installer with stand-ins for privileged commands.
# A failed pacman transaction must stop before AUR/Flatpak work.
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    log = root / "commands"
    for name, body in {
        "id": "echo 1000",
        "sudo": 'echo "sudo $*" >> "$TEST_LOG"; exit "${TEST_PACMAN_STATUS:-0}"',
        "paru": 'echo "paru $*" >> "$TEST_LOG"',
        "flatpak": 'echo "flatpak $*" >> "$TEST_LOG"',
    }.items():
        path = root / name
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o755)
    env = dict(os.environ, PATH=str(root) + ":" + os.environ["PATH"], TEST_LOG=str(log))
    script = render(".chezmoiscripts/run_onchange_after_00-install-cachyos-packages.sh.tmpl", "cachyos", True)
    subprocess.run(["bash"], input=script, text=True, env=env, check=True)
    lines = log.read_text().splitlines()
    assert lines[0].startswith("sudo pacman -Syu --needed")
    assert lines[1].startswith("paru -S --needed")
    assert lines[2].startswith("flatpak remote-add")
    log.write_text("")
    failed = subprocess.run(["bash"], input=script, text=True, env=dict(env, TEST_PACMAN_STATUS="1"))
    assert failed.returncode != 0 and len(log.read_text().splitlines()) == 1
print("PASS: native installer orders package operations and stops on package failure (mock commands)")

# The interactive bootstrap must reject piped input before package operations.
result = subprocess.run(["bash"], input=(repo / "install.sh").read_text(), text=True, capture_output=True)
assert result.returncode != 0 and "do not pipe it into bash" in result.stderr
print("PASS: piped bootstrap fails before interactive installation")

# The bootstrap must hand chezmoi init only the repository; a stray positional
# directory (e.g. from a boolean flag given a value) makes init fail.
with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    bin_dir = tmp / "bin"; bin_dir.mkdir()
    calls = tmp / "calls"
    for cmd in ("sudo", "chezmoi", "flatpak"):
        mock = bin_dir / cmd
        mock.write_text(f'#!/bin/sh\necho "{cmd} $*" >> "{calls}"\n')
        mock.chmod(0o755)
    os_release = tmp / "os-release"; os_release.write_text("ID=cachyos\n")
    env = dict(os.environ, PATH=f"{bin_dir}:{os.environ['PATH']}", OS_RELEASE=str(os_release))
    # install.sh requires a terminal on stdin; script(1) supplies a pseudo-terminal.
    subprocess.run(["script", "-qec", "bash " + shlex.quote(str(repo / "install.sh")), "/dev/null"],
                   env=env, check=True, capture_output=True, stdin=subprocess.DEVNULL)
    inits = [l for l in calls.read_text().splitlines() if l.startswith("chezmoi init")]
    assert inits == ["chezmoi init --apply newkirkjosh/dotfiles"], inits
print("PASS: bootstrap passes only the repository to chezmoi init")
