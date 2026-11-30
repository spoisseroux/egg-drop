"""Beta (62) row 2 ("Can we build metallic and frosted?"): the Metallic finish's metalness map.

A constant 32x32 scalar map, as the other pet material maps (build_pet_material_maps.py): metalness 166 / 255 (.65).
Not 255: a full metal has no diffuse colour at all, so it goes dark wherever there is nothing to reflect (a
ViewportFrame preview, the garden at night); at .65 the body colour still reads and the reflections still look metal.

    python scripts/build_metallic_map.py

Writes assets/pet-materials/metalness-metallic-166.png. It uploads nothing: see assets/pet-materials/UPLOAD.md.
"""
from __future__ import annotations

import hashlib

from build_pet_material_maps import OUTPUT, png

VALUE = 166
FILE = "metalness-metallic-166.png"


def main() -> None:
    data = png((VALUE, VALUE, VALUE))
    (OUTPUT / FILE).write_bytes(data)
    print(FILE, len(data), "bytes", "sha256", hashlib.sha256(data).hexdigest())


if __name__ == "__main__":
    main()
