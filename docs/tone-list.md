# The tone list (instrument names)

`src\uMc303Tones.pas` holds the MC-303 tone list: 29 banks with 448 tones, and the 12 rhythm sets. It
is copied from the Tone List (pp. 85-89) and the Rhythm set list (pp. 90-93) of the Owner's Manual.

## How a tone is chosen

A tone is a bank number (`CC#00`, 64 to 74 for the tones) and a program number (`PC`, 1 to 128). Each
part has a "Tone Number" at address `00 40 1x 00` that holds both in two bytes:

```
data = [ CC#00 , PC - 1 ]          e.g. "101 Bass 1" (CC#00 64, PC 10)  ->  40 09
```

In the editor it is one number: `CC#00 * 128 + (PC - 1)` (the default, CC#00 64 and PC 1, is 8192, the
first tone "Lead TB 1"). The "instrument" box on the mixer page shows the name; click it to choose from
a menu with a submenu per bank. A part that is used for a rhythm set (see "mixer setup 2") shows the
name of the rhythm set instead, taken from the program number.

## What the tests check

`tests\TestMc303Tones.pas` checks the structure: the number of tones in every bank (against the last
tone number printed for that bank), no two tones with the same (bank number, program number), the bank
numbers running 64, 65, 66, ... for each program number, and three tones that the Roland notes
"Advanced MIDI Programming with the MC-303" give with their numbers (101 Bass 1 = CC#00 64 and PC 10,
12str.Guitar = 65 and 58, Sky Vox = 71 and 35). The rhythm sets are checked against the same notes
(HipHop = PC 81, House = 41, Techno Set2 = 57).

## Entries that differ from the printed list

A few lines of the printed list have a number that repeats another tone or leaves a gap, probably
typing errors in the manual (or misread from the scan). They are set so that the numbering is
consistent, and are worth a look on a real MC-303:

| Tone | Printed | Used |
|---|---|---|
| Church Org.1 (bank 11) | 50 / 64 (same as Dist.Organ) | 51 / 64 |
| Open Cuica (bank 20) | 91 / 65 (same as Mute Pandeiro) | 92 / 65 |
| 78 Cowbell (bank 21) | 97 / 65 (same as 808 Cowbell) | 97 / 66 |
| Conga, entry 14 (bank 20) | "Hi Conga Mute", 89 / 67 (the name repeats entry 12) | "Lo Conga Mute", 89 / 67 |
| 808 Conga (bank 20) | 89 / 70 (leaves 69 empty) | 89 / 69 |

The program numbers 61 and 75 are not used in the list (the Guitar bank ends at 60 and the Brass
Section starts at 62; Ethnic ends at 74 and Hit starts at 76). The tone "Latin Menu" (bank 20) is a
kit of 16 percussion sounds.

## Not verified on a real MC-303

- That the second data byte is `PC - 1` (the manual shows the program number as 1-128 with the data
  range 00-7F, and the default as `40 00`, which is CC#00 64 and PC 1).
- Choosing a rhythm set only sets the program number and keeps the bank number as it was. The manual
  says the rhythm part reacts to a program change without a bank select, so which bank number to
  send for a rhythm set has to be tried on the unit.
