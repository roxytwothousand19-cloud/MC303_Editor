# MC303_Editor

Editor for Roland MC-303.

The editor is written in Lazarus (LCL). The editor screen is a frame (`TMc303Frame`), so the same
editor can run as a stand-alone program (`MC303.lpr`, a window that holds the frame) and later be
hosted inside the VSR-880 recorder software.

## Shared code (RolandSysShared)

The Roland SysEx code (`uRolandSysEx`) and RtMidi (the Pascal binding, DLLs and static libraries)
live in a separate repository,
[RolandSysShared](https://codeberg.org/RamonvanderSluis/RolandSysShared), which is shared with the
VSR-880 recorder software. It is not part of this repository, so clone it as a folder named
`shared`, next to this project:

```
delphi\
  shared\          <- git clone https://codeberg.org/RamonvanderSluis/RolandSysShared.git shared
  MC303_V2\        <- this project
```

The project expects it at `..\shared` (the unit search path in `MC303.lpi` has `..\shared` and
`..\shared\rtmidi\rtmidi-dll`). `RtMidi.pas` finds `rtmidi.dll` in `shared\rtmidi\rtmidi-dll\Win32`
by itself when you run the program from the IDE or from `bin\`.

## Building

With Lazarus 3 / Free Pascal 3.2.2. The knobs are drawn with
[BGRABitmap](https://github.com/bgrabitmap/bgrabitmap) (smooth edges), whose source is expected two
levels above this project, as for the VSR-880 project:

```
Documents\
  lazarus-packages\
    bgrabitmap\bgrabitmap\   <- the BGRABitmap units
  delphi\
    shared\
    MC303_V2\
```

```
lazbuild MC303.lpi
```

The program ends up in `bin\MC303.exe`.

## Using the editor

Pick the MIDI in and out ports of the MC-303 at the top and press **Connect** (the choice is
remembered in `MC303.ini` next to the program). On connecting the editor asks the MC-303 for its
current values, so the knobs go to where the unit is. Turning a knob sends the value to the MC-303
(only the last value per parameter is sent while you drag, with at least 40 ms between messages),
and a value the MC-303 sends is shown on the knob without being sent back. The box at the bottom
shows every message sent (TX) and received (RX) in hex, which helps when something does not answer.
Click the "MIDI log" bar above it to hide the box (the window gets lower) or show it again; the
choice is remembered in `MC303.ini`.

Hold the mouse over a knob, fader, switch, display or instrument box and the value display at the top
shows its name and current value, without changing anything (when the mouse leaves, it shows the last
changed value again). The whole row it belongs to also lights up in a lighter grey: the part on the
mixer pages, the note on the drum page, the controller source (mod, bend, ...) in the LFO table. A page
says what a row is by overriding `RowOf`; the controls and the lighter band are handled by `TMc303Page`.

The tabs at the top (or the knob at the top right, which stays in step with them) choose the page. Built so far:

- **sys-effects**: delay/reverb and flanger/chorus (system parameters, which do not depend on the
  unit's mode).
- **mixer setup 1**: for each of the 16 parts the on/off switch (Rx. note message), the instrument,
  the level (a fader), pan, TVF cutoff and resonance, envelope attack, decay and release, vibrato
  rate, depth and delay, and the sends to chorus and reverb. The display at the top shows the value of the last
  changed parameter. The parts are numbered 1-16 as the MIDI channels of sound module mode. The
  instrument is the name of the tone (or of the rhythm set for a rhythm part) in a light blue box;
  click it for a menu with a submenu per bank (448 tones and the 12 rhythm sets, see
  `docs\tone-list.md`). On connecting, each part is read with four messages (the tone number, the
  switch, the range from level to reverb send, and the tone modify range) instead of fifteen.
- **mixer setup 2**: for each of the 16 parts the velocity sense (depth, offset), the key range (low,
  high), the controller numbers CC1 and CC2 (0-95), the pitch (key shift and the fine offset), whether
  the part is used for a rhythm set (off, map 1, map 2), the assign mode (single, limited-multi,
  full-multi) and 17 on/off switches (A-Q): pitch bend, CAf, program change, control change, PAf,
  note message, RPN, NRPN, modulation, volume, panpot, expression, hold 1, portamento, sostenuto,
  soft, and poly (on) or mono (off). When you open the page each part is read with one message of 33
  bytes. The fine pitch offset is sent as two nibbles (half bytes) as the MC-303 wants: value =
  high nibble * 16 + low nibble, so 80H (`08 00`) is 0 Hz. The note range is shown as MIDI note
  numbers.
- **LFO/ADSR**: one part at a time (the buttons 1-16 under the "part" caption pick the part). Per part the LFO wave
  form, attack, decay and release with a drawing of the envelope, and a matrix of all six controller
  sources (mod, bend, CAf, PAf, CC1, CC2) as rows with 11 values each as columns: pitch, TVF cutoff and
  amplitude, and per LFO (1 and 2) the rate, pitch depth, TVF depth and TVA depth. Everything is in
  view at once, with nothing to switch. Picking another part moves the knobs to it and asks the MC-303
  for it with 8 messages. Attack, decay and release are the same parameters as on the mixer page, so
  a change shows on both. Bend has its own pitch range (0 to +24 semitones), the others -24 to +24. There is no sustain: the MC-303 does not have one
  (see `docs\screens-check.md`), so the drawing is only a sketch with a fixed plateau, to show
  whether the sound gets faster or slower. The displays show the raw values (0-127), not yet cent,
  Hz or percent: that conversion has to be measured on the unit first.
- **drum setup** (not in the old program): the drum map settings, per note and per map (MAP 1 or MAP 2,
  chosen with the knob at the top left of the page). Per note (B-1 to B8, the notes a rhythm set uses):
  the note it plays (pitch), level (a fader), pan (0 is random), reverb send, chorus send, assign
  group (0 is none) and the note off and note on switches. The rows are built the first time you open
  the page and scroll. Opening the page, or changing the map, reads the settings with eight messages
  (one per setting, for all 109 notes at once, because the addresses of consecutive notes are
  consecutive). Next to each note the page shows the sound it plays in a rhythm set (the Rhythm set list
  in the manual, see `docs/rhythm-sets.md`) and its Mute group; the list "sound names of" in the header
  follows the rhythm part that uses the map until you pick a set. The defaults shown before the unit has
  answered are guesses; the manual gives none for these settings.
- **MIDI setup**: the same screen as the MIDI tab of the VSR-880 recorder software: an orange panel with
  one line per setting and a tick or a red cross on the right. The lines are the MIDI port (the chosen
  in and out), MIDI OUT (TX) open, MIDI IN (RX) open, and whether the MC-303 answers (it shows the
  Device ID and the model). What does not tick says how to fix it. A click on a line does something:
  on the port line it connects, or (when connected) takes the next port and connects again; on the
  other lines it repeats the test (an Identity Request and a system parameter). The editor shows this
  page when it starts. The frame draws it from the lines the host gives it (`SetMidiChecks`, made by
  `uMc303MidiChecks` from the state of the connection) and does not open MIDI itself.
- **patterns** (reference): the preset patterns (A-01 to C-33: tempo, measures, name, author), the preset
  phrases (E-01 to i-11: category, type, measures) and the arpeggio styles (style, motifs, beat pattern,
  accent and shuffle rate) from the manual (pp. 94-98), in lists you can search. Click an arpeggio style
  to read the motifs it allows in full. These are lists to look at: patterns, songs and the arpeggiator
  work in Normal mode (not in Sound Module mode, which this editor is for) and the Roland notes have no
  SysEx addresses for them, so nothing is sent to the MC-303. The data is in
  `docs\preset-patterns.txt`, `docs\preset-phrases.txt` and `docs\arpeggio-styles.txt`; make
  `src\uMc303Patterns.pas` again from them with `bash tools/make_presets.sh`. Like the rhythm set names,
  the manual pages are scans that were read by eye, so a few details may be wrong.

The ports can still be chosen with the boxes in the bar at the top. The **size** box there shows the
whole editor at 100%, 85% or 70% of its design size (see "Scaling" below); the choice is remembered in
`MC303.ini`. See `docs\screens-check.md` for what has to be different from the old program. The part
parameters rely on the part blocks that still have to be confirmed on a real MC-303 (see the same
document).

The SysEx and the connection come from the shared repository (`uRolandSysEx`, `uRolandChannel`); the
editor screen itself does not open any MIDI port (`TMc303Frame`), so a host such as the VSR-880
software can give it its own connection.

## Saving and loading settings

The **Save** and **Load** buttons next to **MIDI log** at the bottom save the settings to a text file
(`.mc303`) and load them again. The file is one line per value, made of the parameter names, so you can
read and edit it by hand:

```
MC-303 editor settings 1
system|Master Volume=100
part 3|Part Level=90
drum 1 36|Drum Level=110
```

Only the values the editor knows are in a file: what it has read from the MC-303 and what you changed. On
connecting it reads the system settings and the first pages of each part; a page that is not opened yet
(the LFO table, the drum setup, mixer setup 2) has not read its values and is not in the file. Open those
pages first, with the MC-303 connected, if you want them in the file. Loading shows each value on the
screen and sends it to the MC-303 (with the 40 ms between messages, so a large file takes a while; the
status in the top bar counts what is left). It asks first when you are connected, because it overwrites
what the MC-303 has now. Lines that are not valid (an unknown name, a value out of range) are skipped and
counted. Not connected, a loaded file only shows on the screen, and connecting replaces it with the
values of the MC-303. The format and its tests are in `uMc303Settings` (`TestSettings`).

## Structure of the screen

`TMc303Frame` (`src\uMc303Frame.pas`) is only the shell: the header (title, the display with the last
changed value, the page knob) and the passing on of messages. Each page is a frame of its own in a
unit of its own, so a page can be built, tested and loaded in a host without the rest:

| Page | Unit | Frame |
|---|---|---|
| sys-effects | `uMc303PageEffects` | `TEffectsPage` |
| mixer setup 1 | `uMc303PageMixer1` | `TMixer1Page` |
| mixer setup 2 | `uMc303PageMixer2` | `TMixer2Page` |
| LFO/ADSR | `uMc303PageLfo` | `TLfoPage` |
| drum setup | `uMc303PageDrum` | `TDrumPage` |
| MIDI setup | `uMc303PageMidi` | `TMidiPage` |
| patterns | `uMc303PagePatterns` | `TPatternsPage` |

All pages inherit from `TMc303Page` (`uMc303Page`), which has `Build` (put the controls down),
`Activate` (the page is shown), `RequestData` (ask the unit for what is in view) and `ValuesChanged`
(a value changed somewhere). They share one `TMc303Registry` (`uMc303Registry`): it remembers for every
knob, fader, switch or display which parameter and which part it shows, and a copy of every value we
know. That is what lets a parameter that sits on two pages (attack is on the mixer and the LFO page)
stay equal on both, and lets the LFO and drum pages switch their knobs to another source, part or map.

A new page: make a frame that inherits from `TMc303Page`, override `Build` and put the controls down
with `Registry.AddKnob`, `CreateKnob`, `CreateFader`, `CreateSwitch` and `AddLabel`; add it in
`TMc303Frame.Create`. A host that wants only some pages creates them itself (`TXxxPage.Create`, set
`Parent`, call `Setup` with a `TMc303Registry`, and hook up the registry's `OnUserChange`, `OnNeedData`
and `OnNeedRange`).

## Buttons

`src\uGlassButton.pas` is the button (`TGlassButton`) used for the page tabs, the part buttons 1-16 on
the LFO page, Connect and the MIDI log. It has the shape of the buttons of the VSR-880 software, but is
white translucent glass (the panel shows through) with a small LED on top that burns red when the button
is on (`Down`) and is dark red when it is off; the caption is under the LED. A plain button follows what
the code puts in `Down` (Connect: lit while connected), `AutoToggle` makes a click switch it (the MIDI
log), and buttons with the same `GroupIndex` and parent are a group of which one is on (tabs, parts). The
API follows `TSpeedButton` (`Caption`, `Down`, `GroupIndex`, `AllowAllUp`, `OnClick`, `Click`). It is not
a registered component; create it in code.

## Scaling

`TMc303Frame.SetScale(percent)` shows the whole editor at a percentage of its design size (900 x 554
pixels at 100%), for a smaller window or a panel in the host. `ScaledWidth` and `ScaledHeight` give the
size the host has to give the frame. Every control is placed at its design position (at 100%), and
`uMc303Scale` calculates each position, size and font from that design size every time, so going from
100% to 70% and back gives exactly the starting layout, with no rounding drift. Controls built later
(the drum rows are built the first time you open the page) are put on the current scale when they are
built. The top bar of the stand-alone window (ports, connect, size) does not scale; the smallest size
(70%, 630 pixels wide) still shows all of it.

## Knobs

`src\uKnob.pas` is a rotary knob (`TKnob`) in two forms, as in the old program: a round dial with a
ring of ticks, and a selector with the names of its positions around it. It is not a registered
component; create it in code (see `src\uMc303Registry.pas`). It is split in three layers, so the same
logic can be used for FMX later:

- `uKnobModel`: value, angle and how mouse, wheel and keys change the value (no drawing, no LCL).
- `uKnobPaint`: draws the knob on a BGRABitmap.
- `uKnob`: the LCL control (mouse, wheel, keyboard, focus and the names around a selector).

Dial: drag up or down (Shift for fine). Selector: click or drag around the knob. Wheel: one step
(Shift: a tenth of the range). Keys: arrows, PgUp/PgDn, Home/End. Double-click: back to the default.

## LED display

`src\uSegDisplay.pas` is the red seven-segment display (`TSegDisplay`) that shows the value under a
knob. Lit segments are bright, unlit ones are a dark shadow, as on a real LED display. Same three
layers as the knob: `uSegModel` (which segments a character lights and how a number is put in a fixed
number of digits, no drawing), `uSegPaint` (draws it on a BGRABitmap) and `uSegDisplay` (the LCL
control). `Value` shows a number in `Digits` digits (with leading zeros: `070`; too big: `---`; negative
numbers get a `-`), `Text` shows letters that can be made with seven segments, and `LitColor` sets
the colour (red by default, green as for the pan display of the old program).

## Fader

`src﫞r.pas` is a slider (`TFader`), lying or standing (`Vertical`; the minimum is then at the
bottom), used for the level of each part. Same layers as the knob: `uFaderModel` (where the handle
stands for a value and which value belongs to a spot on the track, no drawing; the range is the
same as the knob's), `uFaderPaint` (draws it on a BGRABitmap: a dark track with a green fill up to the
handle) and `uFader` (the LCL control). Click or drag to set it; Shift moves the handle four times slower
for fine setting. Wheel: one step (Shift: a tenth of the range). Keys: arrows, PgUp/PgDn, Home/End.
Double-click: back to the default.

## Tests

Console programs, built with FPC from the `tests` folder:

```
mkdir ..\.build
fpc -Fu..\src -Fu..\..\shared -FE..\.build -FU..\.build TestMc303Sysex.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestKnobModel.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestSegModel.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestEnvelope.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestMc303Tones.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestFaderModel.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestMidiChecks.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestDrums.pas
fpc -Fu..\src -Fu..\..\shared -FE..\.build -FU..\.build TestSettings.pas
fpc -Fu..\src -FE..\.build -FU..\.build TestPatterns.pas
fpc -Fu..\..\shared\rtmidi\rtmidi-dll -FE..\.build -FU..\.build ListMidiPorts.pas
```

- `TestMc303Sysex` checks the MC-303 SysEx messages against the examples in the Roland documentation,
  and the addresses, ranges and defaults of all parameters (including the 66 controller settings and
  the drum setup for both maps and all 128 notes).
- `TestKnobModel` checks the calculations behind the knob.
- `TestSegModel` checks the segments per character and how numbers are put in digits.
- `TestEnvelope` checks the shape calculation of the envelope drawing.
- `TestMc303Tones` checks the tone list (the number of tones per bank, unique and consecutive
  numbers, and the tones named in the Roland notes) and the note names.
- `TestFaderModel` checks the fader's track and the conversion between value and handle position
  (lying and standing).
- `TestMidiChecks` checks the lines of the MIDI page for each state of the connection (which tick,
  the texts, comparing).
- `TestDrums` checks the rhythm set sound names (every note has a name in every set, the Mute groups,
  the order of the sets and a number of names that could be read clearly from the manual).
- `TestSettings` checks the settings file: the lines, that every parameter reads back (lowest and
  highest value), that no two parameter names clash, and what happens with invalid lines and headers.
- `TestPatterns` checks the reference lists (the counts, the numbering, the ranges and some entries that
  could be read clearly from the manual).
- `ListMidiPorts` lists the MIDI ports through the shared RtMidi.

`TestFrame` builds the whole screen without MIDI and checks the pages: values set with `SetParam` end
up on the right controls (also the instrument names and rhythm parts), the same parameter on two pages
stays equal, a page asks for the right data when you open it (the drum rows are built only the first time),
the drum map and the LFO part switch the knobs, the MIDI page shows the lines it is given and
reports a click, the mouse over a control shows its value in the header and lights its row (mixer,
LFO table, drum page), scaling to 70% and back gives the exact starting layout (also for the drum rows built
later), and a user change is reported. It opens a window for a
moment (needs the LCL, so it is built with lazbuild):

```
lazbuild TestFrame.lpi
..\.build\TestFrame.exe
```

`KnobSheet` draws knobs, LED displays and faders and saves them as a PNG, to check the looks without
starting the editor:

```
lazbuild KnobSheet.lpi
..\.build\KnobSheet.exe knobs.png
```

## Screenshots

### Sys-effects: delay/reverb and flanger/chorus

![Sys-effects](docs/screen1.png)

### LFO / ADSR

![LFO/ADSR](docs/screen2.png)
