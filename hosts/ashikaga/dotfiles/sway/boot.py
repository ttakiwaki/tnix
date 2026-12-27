import argparse
import os
from pathlib import Path
import select
import shlex
import subprocess
import sys
import tempfile


SWAY_DIR = Path(__file__).resolve().parent


def start_locked_session():
    with tempfile.TemporaryDirectory(prefix="sway-boot-", dir=os.environ["XDG_RUNTIME_DIR"]) as directory:
        config = Path(directory) / "config"
        # The bootstrap has no app windows or keybindings until the compositor reports a lock.
        lock_command = shlex.join([sys.executable, __file__, "--enable-desktop", str(config)])
        config.write_text(f"exec awww-daemon\nexec {lock_command}\n")
        return subprocess.run(["sway", "--config", str(config)]).returncode


def enable_desktop(config):
    try:
        read_fd, write_fd = os.pipe()
        with os.fdopen(read_fd, "rb") as ready:
            try:
                locker = subprocess.Popen(
                    [sys.executable, str(SWAY_DIR / "lock.py"), "--ready-fd", str(write_fd)],
                    pass_fds=(write_fd,),
                )
            finally:
                os.close(write_fd)
            if not select.select([ready], [], [], 10)[0] or ready.read(1) != b"\n":
                raise RuntimeError("Swaylock did not report a locked session")

        # Replace the bootstrap before reloading so later reloads use only the normal config.
        config.write_text(f"include {shlex.quote(str(SWAY_DIR / 'config'))}\n")
        subprocess.run(["swaymsg", "reload"], check=True)
        # Sway skips plain exec directives on reload.
        subprocess.Popen(["sh", str(SWAY_DIR / "session-start.sh")])
    except (OSError, RuntimeError, subprocess.SubprocessError) as error:
        print(f"Locked Sway startup failed: {error}", file=sys.stderr)
        subprocess.run(["swaymsg", "exit"], check=False)
        return 1

    return locker.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--enable-desktop", type=Path)
    args = parser.parse_args()
    raise SystemExit(enable_desktop(args.enable_desktop) if args.enable_desktop else start_locked_session())
