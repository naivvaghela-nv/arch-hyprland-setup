#!/usr/bin/env python3
"""Publish one bounded, metadata-free JPEG shared by both lock screens."""
from pathlib import Path
import sys
from tempfile import NamedTemporaryFile
from PIL import Image, ImageOps

target = Path.home() / ".config/hypr/lock-wallpaper.jpg"
with Image.open(sys.argv[1]) as image:
    image.thumbnail((2560, 2560), Image.Resampling.LANCZOS)
    frame = ImageOps.exif_transpose(image).convert("RGB")
    frame.info.clear()
    with NamedTemporaryFile(dir=target.parent, delete=False) as f:
        frame.save(f, "JPEG", quality=91)
    Path(f.name).replace(target)
