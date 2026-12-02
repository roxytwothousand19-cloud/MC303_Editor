# Check of the old screens against the MC-303 documentation

The earlier editor had five screens. This is how they compare with Roland's documentation, so the
new screens do not copy mistakes.

Sources: MC-303 Owner's Manual, MIDI implementation (pp. 101-115, "Parameter Address Map" from
p. 106), the tone and rhythm set lists (pp. 85-93), and the Roland supplemental notes "Advanced MIDI
Programming with the MC-303" and "MC-303 System Exclusive Messages" (SN60).

The screens, numbered as in the old project:

1. Sys-effects: delay/reverb and flanger/chorus (also in the README)
2. LFO / ADSR (also in the README)
3. Mixer setup 1: per part instrument, volume, pan, TVF, envelope, vibrato, sends, reverb and chorus
4. Mixer setup 2: velocity sense, key range, controller numbers, pitch, rhythm use, assign mode, receive switches
5. MIDI devices: port selection (not in the documentation, nothing to compare)

## What is correct

| Screen | Matches the documentation |
|---|---|
| 1 | All controls exist: reverb macro (8 types), character and pre-LPF (0-7), level, time, delay feedback and send to chorus (0-127); chorus macro (8 types), pre-LPF (0-7), level, feedback, delay, rate, depth and send to reverb (0-127). |
| 2 | The 6 wave forms (sine, random 1, random 2, square, saw, triangle) and the 6 controller sources (mod, bend, CAf, PAf, CC1, CC2). Per source 11 values: pitch, TVF cutoff, amplitude, and per LFO rate, pitch depth, TVF depth and TVA depth. The ranges are right: pitch in semitones, TVF cutoff -9600..+9600 cent, LFO rate -10.0..+10.0 Hz, pitch depth 0-600 cent, TVF depth 0-2400 cent, TVA depth 0-100 %. |
| 3 | The columns cutoff/resonance, attack/decay/release, vibrato rate/depth/delay and chorus/reverb send exist (the "tone modify" and send parameters), as do the reverb and chorus blocks on the right. |
| 4 | Velocity sense depth/offset, controller numbers CC1/CC2 (0-95), pitch key shift and fine offset (-12.0..+12.0 Hz), "use for rhythm" (off, map 1, map 2) and assign mode (single, limited-multi, full-multi). |

## What is wrong

1. **Screen 2, amplitude:** the unit is shown as `[Hz]`. In the MC-303 it is `[%]` (-100.0..+100.0).
2. **Screen 2, sustain:** the MC-303 has **no sustain**. The SysEx and NRPN parameters are attack
   time, decay time and release time only (tone modify 5, 6 and 7, NRPN 99, 100 and 102, a relative
   change of -50..+50). The sustain knob and the sustain segment of the envelope drawing have no
   parameter behind them.
3. **Screen 2, bend:** for the **bend** source the pitch range is **0..+24** semitones (data 40H-58H,
   default +2), not -24..+24. Only mod, CAf, PAf, CC1 and CC2 have -24..+24 (data 28H-58H, default 0).
4. **Screen 4, receive switches A-P:** the MC-303 has 16 receive switches per part (addresses
   `1x 03` to `1x 12`): pitch bend, channel pressure, program change, control change, poly pressure,
   note message, RPN, NRPN, modulation, volume, panpot, expression, hold 1, portamento, sostenuto
   and soft. The screen:
   - lacks **Rx. control change**;
   - has **hold1 twice** (K and L); one of them is most likely **volume**, which is also missing;
   - ends with **P: poly o/f**, which is not a receive switch but the separate mono/poly mode
     (`1x 13`).

Small things: "atack" on screen 3 should read "attack", and the key range is shown as high-low where
the MC-303 lists low first, then high (`1x 1D` low, `1x 1E` high).

## What the screens do not have

- Master tune, master key shift and voice reserve (system parameters).
- Scale tuning (12 notes per part), choosing the tone by bank and program change, and the MIDI
  receive channel per part.
- The drum setup: per note pitch, level, assign group, panpot, reverb send, chorus send and
  receive note on/off, for map 1 and map 2.
- Patterns, songs and the bulk dump.

## Things to settle before building the new screens

- **Names of the parts.** "R, 1-7, RP 1-8" are the names in *normal mode*. In *sound module mode*
  the same 16 parts are simply parts 1-16 on MIDI channels 1-16 (the rhythm part is channel 10). The
  address blocks are the same 16; only the names differ. The editor has to know the mode the unit is
  in.
- **Block numbers.** The Owner's Manual gives block 1 for part 1 in sound module mode, while both
  Roland supplemental notes use the block with third address byte `18` for part 1. The code follows
  the notes (see `Mc303PartBlock` in `src/uMc303Sysex.pas`) and the tests reproduce all 16 messages
  from SN60, but this has to be confirmed on a real MC-303.
- **Physical units.** The screens show cent, Hz and percent, but the unit transmits 7-bit values
  (0-127). The documentation does not give the conversion exactly (for example whether 40H is always
  zero, and how 0-127 maps to 0-2400 cent). Measure this on the unit before building the displays.
