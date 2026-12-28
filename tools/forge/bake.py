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

items = {**instruments.PARTS, **masonry.PARTS, **ward.PARTS, **whispers.PARTS, **oculus.PARTS, **relay.PARTS, **lamps.PARTS, **rigging.PARTS, **belfry.PARTS, **clock_room.PARTS, **vigil.PARTS, **mementos.PARTS, **indices.PARTS}
directory, *keys = sys.argv[sys.argv.index("--")+1:]
for key in keys or items:
    items[key]().save(Path(directory)/(key+".bin"))
