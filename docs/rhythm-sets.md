# The rhythm set sounds (drum note names)

`src\uMc303Drums.pas` holds the names of the sounds of the 12 rhythm sets, for each note from 11 to 118
(note 119 has no sound), and the Mute group of each note (which PART button of the unit mutes it: SD, CLP,
BD, TOM/PERC, HH, CYM, HIT or OTHERS). It is taken from the Rhythm set list (pp. 90-93) of the Owner's
Manual. The sets are in the order of `Mc303RhythmSets` (`uMc303Tones`): TR909, TR808&Elec., CR78&TR606,
Jazz, Brush, Jungle, House, Techno 1, 2 and 3, Abstract and HipHop.

The source is the text file `docs\rhythm-sets.txt`, one line per note:
`note|mute group|name in the 12 sets`. The unit was made from it with a script, so change the text and
make the unit again with `bash tools/make_drums.sh`; do not edit the unit by hand.

## How the drum page uses it

The drum page has a list "sound names of" in its header. Next to each note it shows the sound that note
plays in that rhythm set, and the Mute group. The list follows the rhythm part until you pick a set
yourself: it looks for the first part that uses the shown drum map (mixer setup 2, "rhythm use") and takes
the set that belongs to the program number of that part. When no part uses the map, or its program
number is not a rhythm set, the list keeps its choice.

## What is not certain

The manual pages are scans without text, and the names were read from the images by eye (there was no
OCR tool). The tests check the structure (every note has a name in every set, the groups, the order of the
sets) and about twenty names that could be read clearly, but not every name. Expect a few misreads in
the details (for example a "1" or "2" at the end of a name, or "Hi" and "Lo"), mostly in the columns
that repeat. Check them against the manual when you notice one, and correct the text file.
