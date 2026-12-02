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

With Lazarus 3 / Free Pascal 3.2.2:

```
lazbuild MC303.lpi
```

The program ends up in `bin\MC303.exe`.

Tests (console programs, build them with FPC from the `tests` folder):

```
mkdir ..\.build
fpc -Fu..\src -Fu..\..\shared -FE..\.build -FU..\.build TestMc303Sysex.pas
fpc -Fu..\..\shared\rtmidi\rtmidi-dll -FE..\.build -FU..\.build ListMidiPorts.pas
```

- `TestMc303Sysex` checks the MC-303 SysEx messages against the examples in the Roland documentation.
- `ListMidiPorts` lists the MIDI ports through the shared RtMidi.

## Screenshots

### Sys-effects: delay/reverb and flanger/chorus

![Sys-effects](docs/screen1.png)

### LFO / ADSR

![LFO/ADSR](docs/screen2.png)
