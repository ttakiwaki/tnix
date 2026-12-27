import argparse
import colorsys
import json
import os
from pathlib import Path
import pwd
import re
import socket
import subprocess
import tempfile
import time
from xml.sax.saxutils import escape


def lock_accent():
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    try:
        palette = (cache / "wal/colors").read_text().splitlines()
    except (OSError, UnicodeError):
        return "d0b58c"

    colors = [line.strip()[1:] for line in palette if re.fullmatch(r"#[0-9a-fA-F]{6}", line.strip())]
    if len(colors) < 5:
        return "d0b58c"

    # Match the bar's minimum lightness for the wallpaper accent.
    red, green, blue = (component / 255 for component in bytes.fromhex(colors[4]))
    hue, lightness, saturation = colorsys.rgb_to_hls(red, green, blue)
    accent = colorsys.hls_to_rgb(hue, max(lightness, 0.55), saturation)
    return "".join(f"{round(component * 255):02x}" for component in accent)


def artwork(accent, transparent=False):
    # A centered tile leaves the native Swaylock indicator room at (160, 112).
    background = "" if transparent else '<rect width="320" height="224" fill="#18181b"/>'
    caption = "#e4e3e7" if transparent else "#a5a4a9"
    username = escape(pwd.getpwuid(os.getuid()).pw_name)
    hostname = escape(socket.gethostname().partition(".")[0])
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="320" height="224" viewBox="0 0 320 224">
  {background}
  <text x="160" y="25" text-anchor="middle" font-family="JetBrains Mono, monospace"
        font-size="11" fill="{caption}"><tspan fill="#e4e3e7">{username}</tspan>@{hostname}</text>
  <rect x="111" y="35" width="98" height="25" fill="#{accent}"/>
  <text x="160" y="52" text-anchor="middle" font-family="JetBrains Mono, monospace"
        font-size="14" font-weight="bold" fill="#18181b">:locked</text>
  <text x="160" y="181" text-anchor="middle" font-family="JetBrains Mono, monospace"
        font-size="12" fill="{caption}">type password · enter</text>
</svg>"""


def render_badge(path, accent, scale=1, transparent=False):
    subprocess.run(
        ["rsvg-convert", "--zoom", str(scale), "--output", str(path)],
        input=artwork(accent, transparent), text=True, check=True, timeout=2,
    )


def wallpaper_outputs():
    try:
        query = subprocess.run(
            ["awww", "query", "--json"], capture_output=True, text=True, check=True, timeout=1,
        )
        return json.loads(query.stdout).get("", [])
    except (OSError, ValueError, subprocess.SubprocessError):
        return []


def wallpaper_images(directory, accent, wait_for_wallpaper=False):
    outputs = wallpaper_outputs()
    if wait_for_wallpaper:
        deadline = time.monotonic() + 1.5
        while not any(output["displaying"].get("image") for output in outputs) and time.monotonic() < deadline:
            time.sleep(0.1)
            outputs = wallpaper_outputs()

    images = []
    badge = directory / "badge.png"
    for index, output in enumerate(outputs):
        path = output["displaying"].get("image")
        if not path:
            continue

        scale = output["scale"]
        width = round(output["width"] * scale)
        height = round(output["height"] * scale)
        if width <= 0 or height <= 0:
            continue
        size = f"{width}x{height}"
        # Blur a small copy first to avoid processing full-size pixels at lock time.
        reduction = min(1, 480 / max(width, height))
        sample = f"{max(1, round(width * reduction))}x{max(1, round(height * reduction))}"
        image = directory / f"wallpaper-{index}.png"

        try:
            render_badge(badge, accent, scale, transparent=True)
            with Path(path).open("rb") as wallpaper:
                subprocess.run(
                    [
                        "magick", "-limit", "thread", "2", "-[0]", "-auto-orient",
                        "-thumbnail", sample + "^", "-gravity", "center",
                        "-background", "#18181b", "-extent", sample, "-alpha", "remove",
                        "-blur", "0x5", "-fill", "#18181b", "-colorize", "56%",
                        "-resize", size + "!", str(badge), "-compose", "over", "-composite",
                        "-strip", f"PNG24:{image}",
                    ],
                    stdin=wallpaper, check=True, timeout=2,
                )
        except (OSError, subprocess.SubprocessError):
            continue
        images.append(f"{output['name']}:{image}")
    return images


def main(ready_fd=None):
    accent = lock_accent()
    config = Path(__file__).with_name("swaylock.conf")
    command = [
        "swaylock", "--config", str(config),
        "--ring-ver-color", accent, "--key-hl-color", accent,
    ]
    pass_fds = ()
    if ready_fd is not None:
        command += ["--ready-fd", str(ready_fd)]
        pass_fds = (ready_fd,)

    try:
        artwork_directory = tempfile.TemporaryDirectory(prefix="swaylock-", dir=os.environ.get("XDG_RUNTIME_DIR") or None)
    except OSError:
        return subprocess.run(command, pass_fds=pass_fds).returncode

    with artwork_directory:
        directory = Path(artwork_directory.name)
        images = wallpaper_images(directory, accent, wait_for_wallpaper=ready_fd is not None)
        if images:
            command += ["--scaling", "fill"]
            for image in images:
                command += ["--image", image]
        else:
            image = directory / "lock.png"
            try:
                render_badge(image, accent)
            except (OSError, subprocess.SubprocessError):
                # A missing renderer should still leave a working native lock screen.
                pass
            else:
                command += ["--image", str(image)]
        return subprocess.run(command, pass_fds=pass_fds).returncode


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ready-fd", type=int)
    raise SystemExit(main(parser.parse_args().ready_fd))
