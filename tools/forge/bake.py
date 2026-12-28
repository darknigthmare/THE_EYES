"""Rebuild one or more original instrument castings. See README.md."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import instruments
import masonry
import ward
import whispers
import oculus
import relay
import lamps
import rigging
import belfry
import clock_room
import vigil
import mementos
import indices
import masques
import tow
import looking
import plummet
import organ

items = {}
for module in (instruments, masonry, ward, whispers, oculus, relay, lamps, rigging, belfry, clock_room, vigil, mementos, indices, masques, tow, looking, plummet, organ):
    overlap = set(items).intersection(module.PARTS)
    if overlap:
        raise ValueError(f"{module.__name__} would overwrite {sorted(overlap)}")
    items.update(module.PARTS)
directory, *keys = sys.argv[sys.argv.index("--")+1:]
for key in keys or items:
    items[key]().save(Path(directory)/(key+".bin"))
