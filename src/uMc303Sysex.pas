unit uMc303Sysex;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De SysEx-parameters van de Roland MC-303 als gewone gegevens (MIDI Implementation, Section 3,
  "Parameter Address Map", model-ID 00 03). Geen MIDI-toegang en geen UI: de unit maakt alleen
  de berichten; het bouwen zelf doet uRolandSysEx (repo RolandSysShared).

  Een adres is 4 bytes: 00 40 <derde> <offset>.
    - Systeemparameters: derde byte 00 of 01.
    - Partparameters:    derde byte = (groep shl 4) or blok, groep 1 (offset 00..4B) of 2
                         (offset 00..5A, de controller-instellingen). Het blok hangt af van het
                         partnummer, zie Mc303PartBlock.

  De controller-instellingen (groep 2) zijn zes bronnen (mod, bend, CAf, PAf, CC1, CC2) met elk 11
  waarden die op een vast patroon liggen: bron * 16 + waarde. Die staan niet een voor een in de
  tabel maar worden bij het starten opgebouwd, zie Mc303CtlParam.

  Nog niet opgenomen: de rest van de partparameters, de drum-setup (00 41 ..) en de bulk dump. }

interface

uses
{$IFnDEF FPC}
  System.SysUtils,
{$ELSE}
  SysUtils,
{$ENDIF}
  uRolandSysEx;

const
  MC303_MODEL_1        = $00;
  MC303_MODEL_2        = $03;
  MC303_DEVICE_DEFAULT = $10;      // device-ID 17 (10H)
  MC303_PARTS          = 16;
  MC303_DRUM_MAPS      = 2;        // MAP 1 en MAP 2
  MC303_DRUM_NOTES     = 128;
  MC303_MAX_SLOT       = MC303_DRUM_MAPS * MC303_DRUM_NOTES - 1;   // het hoogste "deel" (zie msDrum)

type
  { msDrum: de drum-setup (00 41 ..), per kaart (MAP 1 of 2) en per noot. Het "deel" van zo'n
    parameter is een plek (slot) 0..255: kaart * 128 + notennummer, zie Mc303DrumSlot. }
  TMc303Scope = (msSystem, msPart, msDrum);

  TMc303ParamId = (
    // systeem
    mpMasterTune, mpMasterVolume, mpMasterKeyShift, mpMasterPan,
    // voice reserve: 16 bytes in de volgorde van het adres (deel 10, 1..9, 11..16), zie Mc303VoiceReserveId
    mpVoiceReserve10, mpVoiceReserve1, mpVoiceReserve2, mpVoiceReserve3, mpVoiceReserve4,
    mpVoiceReserve5, mpVoiceReserve6, mpVoiceReserve7, mpVoiceReserve8, mpVoiceReserve9,
    mpVoiceReserve11, mpVoiceReserve12, mpVoiceReserve13, mpVoiceReserve14, mpVoiceReserve15,
    mpVoiceReserve16,
    mpReverbMacro, mpReverbCharacter, mpReverbPreLpf, mpReverbLevel, mpReverbTime,
    mpReverbDelayFeedback, mpReverbSendToChorus,
    mpChorusMacro, mpChorusPreLpf, mpChorusLevel, mpChorusFeedback, mpChorusDelay,
    mpChorusRate, mpChorusDepth, mpChorusSendToReverb,
    // part
    mpToneNumber, mpRxChannel, mpRxNoteMessage,
    mpPartLevel, mpPartPan, mpChorusSend, mpReverbSend,
    mpToneVibratoRate, mpToneVibratoDepth, mpToneCutoff, mpToneResonance,
    mpToneAttack, mpToneDecay, mpToneRelease, mpToneVibratoDelay,
    // de ontvangstschakelaars en de rest van de part-instellingen (adres 1x 03 t/m 1x 23)
    mpRxPitchBend, mpRxChPressure, mpRxProgramChange, mpRxControlChange, mpRxPolyPressure,
    mpRxRpn, mpRxNrpn, mpRxModulation, mpRxVolume, mpRxPanpot, mpRxExpression, mpRxHold1,
    mpRxPortamento, mpRxSostenuto, mpRxSoft, mpMonoPoly, mpAssignMode, mpUseForRhythm,
    mpPitchKeyShift, mpPitchOffsetFine, mpVelocitySenseDepth, mpVelocitySenseOffset,
    mpKeyRangeLow, mpKeyRangeHigh, mpCc1Number, mpCc2Number, mpRxBankSelect,
    // de drum-setup per noot (adres 00 41 <kaart * 16 + 1..8> <noot>), in de volgorde van het adres
    mpDrumPlayNote, mpDrumLevel, mpDrumAssignGroup, mpDrumPanpot, mpDrumReverbSend,
    mpDrumChorusSend, mpDrumRxNoteOff, mpDrumRxNoteOn,
    mpLfoWaveform,
    // scale tuning: per part 12 bytes (C t/m B), in cent, 40H is 0
    mpScaleTuningC, mpScaleTuningCs, mpScaleTuningD, mpScaleTuningDs, mpScaleTuningE, mpScaleTuningF,
    mpScaleTuningFs, mpScaleTuningG, mpScaleTuningGs, mpScaleTuningA, mpScaleTuningAs, mpScaleTuningB,
    // de controller-instellingen per bron, elk 11 waarden in de volgorde van TMc303Ctl
    mpModPitch, mpModCutoff, mpModAmp, mpModLfo1Rate, mpModLfo1Pitch, mpModLfo1Tvf, mpModLfo1Tva,
    mpModLfo2Rate, mpModLfo2Pitch, mpModLfo2Tvf, mpModLfo2Tva,
    mpBendPitch, mpBendCutoff, mpBendAmp, mpBendLfo1Rate, mpBendLfo1Pitch, mpBendLfo1Tvf,
    mpBendLfo1Tva, mpBendLfo2Rate, mpBendLfo2Pitch, mpBendLfo2Tvf, mpBendLfo2Tva,
    mpCafPitch, mpCafCutoff, mpCafAmp, mpCafLfo1Rate, mpCafLfo1Pitch, mpCafLfo1Tvf, mpCafLfo1Tva,
    mpCafLfo2Rate, mpCafLfo2Pitch, mpCafLfo2Tvf, mpCafLfo2Tva,
    mpPafPitch, mpPafCutoff, mpPafAmp, mpPafLfo1Rate, mpPafLfo1Pitch, mpPafLfo1Tvf, mpPafLfo1Tva,
    mpPafLfo2Rate, mpPafLfo2Pitch, mpPafLfo2Tvf, mpPafLfo2Tva,
    mpCc1Pitch, mpCc1Cutoff, mpCc1Amp, mpCc1Lfo1Rate, mpCc1Lfo1Pitch, mpCc1Lfo1Tvf, mpCc1Lfo1Tva,
    mpCc1Lfo2Rate, mpCc1Lfo2Pitch, mpCc1Lfo2Tvf, mpCc1Lfo2Tva,
    mpCc2Pitch, mpCc2Cutoff, mpCc2Amp, mpCc2Lfo1Rate, mpCc2Lfo1Pitch, mpCc2Lfo1Tvf, mpCc2Lfo1Tva,
    mpCc2Lfo2Rate, mpCc2Lfo2Pitch, mpCc2Lfo2Tvf, mpCc2Lfo2Tva);

  { De bronnen die een klank kunnen veranderen, en de 11 waarden per bron. }
  TMc303Source = (srcMod, srcBend, srcCaf, srcPaf, srcCc1, srcCc2);
  TMc303Ctl = (ctlPitch, ctlCutoff, ctlAmp, ctlLfo1Rate, ctlLfo1Pitch, ctlLfo1Tvf, ctlLfo1Tva,
    ctlLfo2Rate, ctlLfo2Pitch, ctlLfo2Tvf, ctlLfo2Tva);

  TMc303Param = record
    Name: string;
    Scope: TMc303Scope;
    Third: Byte;           // systeem: derde adresbyte; part: groep (1 of 2)
    Offset: Byte;          // vierde adresbyte
    Min, Max: Integer;     // geldige waarden van de ene databyte
    Default: Integer;
  end;

const
  { De parameters tot en met de LFO-golfvorm. Mc303Params (hieronder) is deze tabel plus de
    controller-instellingen. }
  cBaseParams: array[mpMasterTune..mpScaleTuningB] of TMc303Param = (
    // 4 nibbles (00 04 00 00 = 0 cent): waarde 018H..7E8H, (waarde - 400H) / 10 is het aantal cent
    (Name: 'Master Tune';           Scope: msSystem; Third: 0; Offset: $00; Min: $018; Max: $7E8; Default: $400),
    (Name: 'Master Volume';         Scope: msSystem; Third: 0; Offset: $04; Min: 0;  Max: 127; Default: 127),
    (Name: 'Master Key-Shift';      Scope: msSystem; Third: 0; Offset: $05; Min: $28; Max: $58; Default: $40),
    (Name: 'Master Pan';            Scope: msSystem; Third: 0; Offset: $06; Min: 1;  Max: 127; Default: $40),

    // het aantal noten dat een part minstens mag spelen (00 40 01 10 + 16 bytes); samen hooguit 28
    (Name: 'Voice Reserve Part 10'; Scope: msSystem; Third: 1; Offset: $10; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 1';  Scope: msSystem; Third: 1; Offset: $11; Min: 0;  Max: 28;  Default: 6),
    (Name: 'Voice Reserve Part 2';  Scope: msSystem; Third: 1; Offset: $12; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 3';  Scope: msSystem; Third: 1; Offset: $13; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 4';  Scope: msSystem; Third: 1; Offset: $14; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 5';  Scope: msSystem; Third: 1; Offset: $15; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 6';  Scope: msSystem; Third: 1; Offset: $16; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 7';  Scope: msSystem; Third: 1; Offset: $17; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 8';  Scope: msSystem; Third: 1; Offset: $18; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 9';  Scope: msSystem; Third: 1; Offset: $19; Min: 0;  Max: 28;  Default: 2),
    (Name: 'Voice Reserve Part 11'; Scope: msSystem; Third: 1; Offset: $1A; Min: 0;  Max: 28;  Default: 0),
    (Name: 'Voice Reserve Part 12'; Scope: msSystem; Third: 1; Offset: $1B; Min: 0;  Max: 28;  Default: 0),
    (Name: 'Voice Reserve Part 13'; Scope: msSystem; Third: 1; Offset: $1C; Min: 0;  Max: 28;  Default: 0),
    (Name: 'Voice Reserve Part 14'; Scope: msSystem; Third: 1; Offset: $1D; Min: 0;  Max: 28;  Default: 0),
    (Name: 'Voice Reserve Part 15'; Scope: msSystem; Third: 1; Offset: $1E; Min: 0;  Max: 28;  Default: 0),
    (Name: 'Voice Reserve Part 16'; Scope: msSystem; Third: 1; Offset: $1F; Min: 0;  Max: 28;  Default: 0),

    (Name: 'Reverb Macro';          Scope: msSystem; Third: 1; Offset: $30; Min: 0;  Max: 7;   Default: 4),
    (Name: 'Reverb Character';      Scope: msSystem; Third: 1; Offset: $31; Min: 0;  Max: 7;   Default: 4),
    (Name: 'Reverb Pre-LPF';        Scope: msSystem; Third: 1; Offset: $32; Min: 0;  Max: 7;   Default: 0),
    (Name: 'Reverb Level';          Scope: msSystem; Third: 1; Offset: $33; Min: 0;  Max: 127; Default: 64),
    (Name: 'Reverb Time';           Scope: msSystem; Third: 1; Offset: $34; Min: 0;  Max: 127; Default: 64),
    (Name: 'Reverb Delay Feedback'; Scope: msSystem; Third: 1; Offset: $35; Min: 0;  Max: 127; Default: 0),
    (Name: 'Reverb Send To Chorus'; Scope: msSystem; Third: 1; Offset: $36; Min: 0;  Max: 127; Default: 0),

    (Name: 'Chorus Macro';          Scope: msSystem; Third: 1; Offset: $38; Min: 0;  Max: 7;   Default: 2),
    (Name: 'Chorus Pre-LPF';        Scope: msSystem; Third: 1; Offset: $39; Min: 0;  Max: 7;   Default: 0),
    (Name: 'Chorus Level';          Scope: msSystem; Third: 1; Offset: $3A; Min: 0;  Max: 127; Default: 64),
    (Name: 'Chorus Feedback';       Scope: msSystem; Third: 1; Offset: $3B; Min: 0;  Max: 127; Default: 8),
    (Name: 'Chorus Delay';          Scope: msSystem; Third: 1; Offset: $3C; Min: 0;  Max: 127; Default: 80),
    (Name: 'Chorus Rate';           Scope: msSystem; Third: 1; Offset: $3D; Min: 0;  Max: 127; Default: 3),
    (Name: 'Chorus Depth';          Scope: msSystem; Third: 1; Offset: $3E; Min: 0;  Max: 127; Default: 19),
    (Name: 'Chorus Send To Reverb'; Scope: msSystem; Third: 1; Offset: $3F; Min: 0;  Max: 127; Default: 0),

    // 2 bytes [CC#00, PC - 1]; als een getal CC#00 * 128 + (PC - 1), zie uMc303Tones
    (Name: 'Tone Number';           Scope: msPart; Third: 1; Offset: $00; Min: 0;  Max: 16383; Default: 8192),
    (Name: 'Rx. Channel';           Scope: msPart; Third: 1; Offset: $02; Min: 0;  Max: 16;  Default: 0),   // 16 = OFF
    (Name: 'Rx. Note Message';      Scope: msPart; Third: 1; Offset: $08; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Part Level';            Scope: msPart; Third: 1; Offset: $19; Min: 0;  Max: 127; Default: 100),
    (Name: 'Part Panpot';           Scope: msPart; Third: 1; Offset: $1C; Min: 0;  Max: 127; Default: $40), // 0 = random
    (Name: 'Chorus Send Level';     Scope: msPart; Third: 1; Offset: $21; Min: 0;  Max: 127; Default: 0),
    (Name: 'Reverb Send Level';     Scope: msPart; Third: 1; Offset: $22; Min: 0;  Max: 127; Default: 40),
    (Name: 'Tone Modify 1 (Vibrato Rate)';  Scope: msPart; Third: 1; Offset: $30; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 2 (Vibrato Depth)'; Scope: msPart; Third: 1; Offset: $31; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 3 (TVF Cutoff)';    Scope: msPart; Third: 1; Offset: $32; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 4 (TVF Resonance)'; Scope: msPart; Third: 1; Offset: $33; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 5 (Attack)';        Scope: msPart; Third: 1; Offset: $34; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 6 (Decay)';         Scope: msPart; Third: 1; Offset: $35; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 7 (Release)';       Scope: msPart; Third: 1; Offset: $36; Min: $0E; Max: $72; Default: $40),
    (Name: 'Tone Modify 8 (Vibrato Delay)'; Scope: msPart; Third: 1; Offset: $37; Min: $0E; Max: $72; Default: $40),
    (Name: 'Rx. Pitch Bend';        Scope: msPart; Third: 1; Offset: $03; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. CH Pressure (CAf)'; Scope: msPart; Third: 1; Offset: $04; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Program Change';    Scope: msPart; Third: 1; Offset: $05; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Control Change';    Scope: msPart; Third: 1; Offset: $06; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Poly Pressure (PAf)'; Scope: msPart; Third: 1; Offset: $07; Min: 0; Max: 1;  Default: 1),
    (Name: 'Rx. RPN';               Scope: msPart; Third: 1; Offset: $09; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. NRPN';              Scope: msPart; Third: 1; Offset: $0A; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Modulation';        Scope: msPart; Third: 1; Offset: $0B; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Volume';            Scope: msPart; Third: 1; Offset: $0C; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Panpot';            Scope: msPart; Third: 1; Offset: $0D; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Expression';        Scope: msPart; Third: 1; Offset: $0E; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Hold 1';            Scope: msPart; Third: 1; Offset: $0F; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Portamento';        Scope: msPart; Third: 1; Offset: $10; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Sostenuto';         Scope: msPart; Third: 1; Offset: $11; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Rx. Soft';              Scope: msPart; Third: 1; Offset: $12; Min: 0;  Max: 1;   Default: 1),
    (Name: 'Mono/Poly Mode';        Scope: msPart; Third: 1; Offset: $13; Min: 0;  Max: 1;   Default: 1),   // 0 = mono, 1 = poly
    (Name: 'Assign Mode';           Scope: msPart; Third: 1; Offset: $14; Min: 0;  Max: 2;   Default: 0),   // single, limited-multi, full-multi
    (Name: 'Use For Rhythm Part';   Scope: msPart; Third: 1; Offset: $15; Min: 0;  Max: 2;   Default: 0),   // off, map 1, map 2
    (Name: 'Pitch Key Shift';       Scope: msPart; Third: 1; Offset: $16; Min: $28; Max: $58; Default: $40),
    (Name: 'Pitch Offset Fine';     Scope: msPart; Third: 1; Offset: $17; Min: $08; Max: $F8; Default: $80), // 2 bytes (nibbles)
    (Name: 'Velocity Sense Depth';  Scope: msPart; Third: 1; Offset: $1A; Min: 0;  Max: 127; Default: 64),
    (Name: 'Velocity Sense Offset'; Scope: msPart; Third: 1; Offset: $1B; Min: 0;  Max: 127; Default: 64),
    (Name: 'Key Range Low';         Scope: msPart; Third: 1; Offset: $1D; Min: 0;  Max: 127; Default: 0),
    (Name: 'Key Range High';        Scope: msPart; Third: 1; Offset: $1E; Min: 0;  Max: 127; Default: 127),
    (Name: 'CC1 Controller Number'; Scope: msPart; Third: 1; Offset: $1F; Min: 0;  Max: 95;  Default: 16),
    (Name: 'CC2 Controller Number'; Scope: msPart; Third: 1; Offset: $20; Min: 0;  Max: 95;  Default: 17),
    (Name: 'Rx. Bank Select';       Scope: msPart; Third: 1; Offset: $23; Min: 0;  Max: 1;   Default: 1),
    // drum-setup: Third is het nummer van de instelling (1..8), de noot is het vierde adresbyte
    (Name: 'Drum Play Note Number'; Scope: msDrum; Third: 1; Offset: 0; Min: 0; Max: 127; Default: 60),
    (Name: 'Drum Level';            Scope: msDrum; Third: 2; Offset: 0; Min: 0; Max: 127; Default: 127),
    (Name: 'Drum Assign Group';     Scope: msDrum; Third: 3; Offset: 0; Min: 0; Max: 127; Default: 0),   // 0 = none
    (Name: 'Drum Panpot';           Scope: msDrum; Third: 4; Offset: 0; Min: 0; Max: 127; Default: 64),  // 0 = random
    (Name: 'Drum Reverb Send';      Scope: msDrum; Third: 5; Offset: 0; Min: 0; Max: 127; Default: 127),
    (Name: 'Drum Chorus Send';      Scope: msDrum; Third: 6; Offset: 0; Min: 0; Max: 127; Default: 127),
    (Name: 'Drum Rx. Note Off';     Scope: msDrum; Third: 7; Offset: 0; Min: 0; Max: 1;   Default: 1),
    (Name: 'Drum Rx. Note On';      Scope: msDrum; Third: 8; Offset: 0; Min: 0; Max: 1;   Default: 1),
    (Name: 'LFO Wave Form';         Scope: msPart; Third: 1; Offset: $39; Min: 0;  Max: 5;   Default: 0),

    // scale tuning: -64..+63 cent, data 00H..7FH, 40H = 0 cent (blz. 109); per noot in elke octaaf
    (Name: 'Scale Tuning C';        Scope: msPart; Third: 1; Offset: $40; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning C#';       Scope: msPart; Third: 1; Offset: $41; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning D';        Scope: msPart; Third: 1; Offset: $42; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning D#';       Scope: msPart; Third: 1; Offset: $43; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning E';        Scope: msPart; Third: 1; Offset: $44; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning F';        Scope: msPart; Third: 1; Offset: $45; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning F#';       Scope: msPart; Third: 1; Offset: $46; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning G';        Scope: msPart; Third: 1; Offset: $47; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning G#';       Scope: msPart; Third: 1; Offset: $48; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning A';        Scope: msPart; Third: 1; Offset: $49; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning A#';       Scope: msPart; Third: 1; Offset: $4A; Min: 0;  Max: 127; Default: $40),
    (Name: 'Scale Tuning B';        Scope: msPart; Third: 1; Offset: $4B; Min: 0;  Max: 127; Default: $40)
  );

var
  { Alle parameters: de tabel hierboven en de controller-instellingen, opgebouwd bij het starten
    van het programma. }
  Mc303Params: array[TMc303ParamId] of TMc303Param;

{ De parameter van een controller-instelling: bron en waarde (bijvoorbeeld mod en LFO1-rate). }
function Mc303CtlParam(ASource: TMc303Source; ACtl: TMc303Ctl): TMc303ParamId;

function Mc303Profile: TRolandProfile;

{ Het blokgetal x (0..F) van deel APart (1..16) in het adres. Gebaseerd op de berichten in de
  Roland-notities "MC-303 System Exclusive Messages" (SN60) en "Advanced MIDI Programming";
  die komen overeen, maar het handboek zelf noemt voor deel 1 blok 1. Controleer dat op een echte
  MC-303 voordat je erop vertrouwt. }
function Mc303PartBlock(APart: Integer): Byte;

{ De plek (slot, 0..255) van een noot (0..127) in een drumkaart (0 = MAP 1, 1 = MAP 2): het "deel"
  van een drum-parameter. }
function Mc303DrumSlot(AMap, ANote: Integer): Integer;

{ Adres van een parameter. Voor msSystem is APart onbelangrijk, voor msPart 1..16, voor msDrum
  de plek uit Mc303DrumSlot. Opeenvolgende noten van dezelfde drum-instelling hebben opeenvolgende
  adressen: een opvraging van meer noten tegelijk kan dus vanaf Mc303Addr(id, plek) met het aantal
  noten als grootte. }
function Mc303Addr(AId: TMc303ParamId; APart: Integer = 0): Integer;

{ Bericht om de waarde te zetten (DT1) of op te vragen (RQ1). Een waarde buiten Min..Max geeft
  een ERolandSysEx. }
function Mc303SetParam(ADeviceId: Byte; AId: TMc303ParamId; APart, AValue: Integer): TBytes;
function Mc303RequestParam(ADeviceId: Byte; AId: TMc303ParamId; APart: Integer = 0): TBytes;

{ Zoekt de parameter bij een adres uit een ontvangen DT1. APart is 0 voor een systeemparameter,
  1..16 voor een part en de plek (0..255) voor een drum-parameter. False als het adres bij geen
  enkele bekende parameter hoort. }
function Mc303FindParam(AAddress: Integer; out AId: TMc303ParamId; out APart: Integer): Boolean;

{ Het aantal bytes van de parameter AFirst tot en met ALast, die in hetzelfde blok moeten staan.
  Daarmee vraag je meerdere naast elkaar liggende parameters in een keer op (een RQ1 vanaf
  Mc303Addr(AFirst, part) met deze grootte); het antwoord bevat dan alle bytes ertussen. }
function Mc303RangeSize(AFirst, ALast: TMc303ParamId): Integer;

{ Het aantal databytes van een parameter: 1, behalve de fijne pitch-offset (mpPitchOffsetFine, twee
  halve bytes) en het Tone Number (mpToneNumber): die zijn twee bytes, en de Master Tune
  (mpMasterTune, vier halve bytes). }
function Mc303ParamSize(AId: TMc303ParamId): Integer;

{ De parameter van de voice reserve van deel APart (1..16); de adressen lopen in de volgorde
  deel 10, 1..9, 11..16. }
function Mc303VoiceReserveId(APart: Integer): TMc303ParamId;

{ De databytes voor AValue: een byte, of meer: de fijne pitch-offset als nibbles (hoog, laag), de
  Master Tune als vier nibbles (hoogste eerst) en het Tone Number als [CC#00, PC - 1] (waarde =
  CC#00 * 128 + PC - 1). }
function Mc303ParamBytes(AId: TMc303ParamId; AValue: Integer): TBytes;

{ Leest de waarde van AId uit AData vanaf AIndex (een byte, of twee bytes zoals hierboven). False
  als er te weinig bytes zijn. }
function Mc303ReadValue(AId: TMc303ParamId; const AData: TBytes; AIndex: Integer;
  out AValue: Integer): Boolean;

implementation

const
  cPartBlock: array[1..MC303_PARTS] of Byte =
    ($8, $A, $B, $C, $D, $E, $F, $0, $1, $9, $2, $3, $4, $5, $6, $7);

function Mc303Profile: TRolandProfile;
begin
  Result := RolandProfile([MC303_MODEL_1, MC303_MODEL_2], 4);
end;

function Mc303PartBlock(APart: Integer): Byte;
begin
  if (APart < 1) or (APart > MC303_PARTS) then
    raise ERolandSysEx.CreateFmt('Partnummer %d is niet 1..%d', [APart, MC303_PARTS]);
  Result := cPartBlock[APart];
end;

function Mc303DrumSlot(AMap, ANote: Integer): Integer;
begin
  if (AMap < 0) or (AMap >= MC303_DRUM_MAPS) or (ANote < 0) or (ANote >= MC303_DRUM_NOTES) then
    raise ERolandSysEx.CreateFmt('Kaart %d, noot %d: buiten het bereik', [AMap, ANote]);
  Result := AMap * MC303_DRUM_NOTES + ANote;
end;

function Mc303Addr(AId: TMc303ParamId; APart: Integer): Integer;
var
  lThird: Byte;
begin
  with Mc303Params[AId] do
  begin
    if Scope = msDrum then
    begin
      // 00 41 <kaart * 16 + instelling> <noot>
      if (APart < 0) or (APart > MC303_MAX_SLOT) then
        raise ERolandSysEx.CreateFmt('Drumplek %d is niet 0..%d', [APart, MC303_MAX_SLOT]);
      Exit(RolandAddr([$00, $41, ((APart div MC303_DRUM_NOTES) shl 4) or Third,
        APart mod MC303_DRUM_NOTES]));
    end;
    if Scope = msPart then
      lThird := (Third shl 4) or Mc303PartBlock(APart)
    else
      lThird := Third;
    Result := RolandAddr([$00, $40, lThird, Offset]);
  end;
end;

function Mc303SetParam(ADeviceId: Byte; AId: TMc303ParamId; APart, AValue: Integer): TBytes;
begin
  with Mc303Params[AId] do
    if (AValue < Min) or (AValue > Max) then
      raise ERolandSysEx.CreateFmt('%s: waarde %d valt buiten %d..%d', [Name, AValue, Min, Max]);
  Result := BuildDT1(Mc303Profile, ADeviceId, Mc303Addr(AId, APart), Mc303ParamBytes(AId, AValue));
end;

function Mc303RequestParam(ADeviceId: Byte; AId: TMc303ParamId; APart: Integer): TBytes;
begin
  Result := BuildRQ1(Mc303Profile, ADeviceId, Mc303Addr(AId, APart), Mc303ParamSize(AId));
end;

function Mc303ParamSize(AId: TMc303ParamId): Integer;
begin
  if AId = mpMasterTune then
    Result := 4
  else if AId in [mpPitchOffsetFine, mpToneNumber] then
    Result := 2
  else
    Result := 1;
end;

function Mc303VoiceReserveId(APart: Integer): TMc303ParamId;
begin
  if (APart < 1) or (APart > MC303_PARTS) then
    raise ERolandSysEx.CreateFmt('Partnummer %d is niet 1..%d', [APart, MC303_PARTS]);
  if APart = 10 then
    Result := mpVoiceReserve10
  else if APart < 10 then
    Result := TMc303ParamId(Ord(mpVoiceReserve10) + APart)
  else
    Result := TMc303ParamId(Ord(mpVoiceReserve10) + APart - 1);
end;

function Mc303ParamBytes(AId: TMc303ParamId; AValue: Integer): TBytes;
begin
  Result := nil;
  SetLength(Result, Mc303ParamSize(AId));
  case AId of
    mpMasterTune:
      begin
        // vier nibbles, de hoogste eerst: 400H is 00 04 00 00
        Result[0] := (AValue shr 12) and $0F;
        Result[1] := (AValue shr 8) and $0F;
        Result[2] := (AValue shr 4) and $0F;
        Result[3] := AValue and $0F;
      end;
    mpPitchOffsetFine:
      begin
        // twee nibbles: hoog * 16 + laag
        Result[0] := (AValue shr 4) and $0F;
        Result[1] := AValue and $0F;
      end;
    mpToneNumber:
      begin
        // [CC#00, PC - 1]: de waarde is CC#00 * 128 + (PC - 1)
        Result[0] := (AValue shr 7) and $7F;
        Result[1] := AValue and $7F;
      end;
  else
    Result[0] := AValue and $7F;
  end;
end;

function Mc303ReadValue(AId: TMc303ParamId; const AData: TBytes; AIndex: Integer;
  out AValue: Integer): Boolean;
begin
  AValue := 0;
  Result := False;
  if (AIndex < 0) or (AIndex + Mc303ParamSize(AId) > Length(AData)) then Exit;
  case AId of
    mpMasterTune:
      AValue := ((AData[AIndex] and $0F) shl 12) or ((AData[AIndex + 1] and $0F) shl 8) or
        ((AData[AIndex + 2] and $0F) shl 4) or (AData[AIndex + 3] and $0F);
    mpPitchOffsetFine:
      AValue := ((AData[AIndex] and $0F) shl 4) or (AData[AIndex + 1] and $0F);
    mpToneNumber:
      AValue := ((AData[AIndex] and $7F) shl 7) or (AData[AIndex + 1] and $7F);
  else
    AValue := AData[AIndex];
  end;
  Result := True;
end;

function Mc303FindParam(AAddress: Integer; out AId: TMc303ParamId; out APart: Integer): Boolean;
var
  lId: TMc303ParamId;
  lPart, lThird: Integer;
begin
  Result := False;
  AId := Low(TMc303ParamId);
  APart := 0;
  // de drum-setup (00 41 ..) heeft zoveel adressen dat we hem uit het adres ontleden
  if ((AAddress shr 14) and $7F) = $41 then
  begin
    lThird := (AAddress shr 7) and $7F;
    if ((lThird and $0F) in [1..8]) and ((lThird shr 4) < MC303_DRUM_MAPS) then
    begin
      AId := TMc303ParamId(Ord(mpDrumPlayNote) + (lThird and $0F) - 1);
      APart := (lThird shr 4) * MC303_DRUM_NOTES + (AAddress and $7F);
      Result := True;
    end;
    Exit;
  end;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    if Mc303Params[lId].Scope = msSystem then
    begin
      if Mc303Addr(lId) = AAddress then
      begin
        AId := lId;
        Exit(True);
      end;
    end
    else if Mc303Params[lId].Scope = msPart then
      for lPart := 1 to MC303_PARTS do
        if Mc303Addr(lId, lPart) = AAddress then
        begin
          AId := lId;
          APart := lPart;
          Exit(True);
        end;
end;

function Mc303RangeSize(AFirst, ALast: TMc303ParamId): Integer;
begin
  if (Mc303Params[AFirst].Scope <> Mc303Params[ALast].Scope) or
     (Mc303Params[AFirst].Third <> Mc303Params[ALast].Third) or
     (Mc303Params[ALast].Offset < Mc303Params[AFirst].Offset) then
    raise ERolandSysEx.CreateFmt('%s en %s liggen niet in dezelfde reeks',
      [Mc303Params[AFirst].Name, Mc303Params[ALast].Name]);
  Result := Mc303Params[ALast].Offset - Mc303Params[AFirst].Offset + 1;
end;

function Mc303CtlParam(ASource: TMc303Source; ACtl: TMc303Ctl): TMc303ParamId;
begin
  Result := TMc303ParamId(Ord(mpModPitch) + Ord(ASource) * (Ord(High(TMc303Ctl)) + 1) + Ord(ACtl));
end;

{ Zet Mc303Params in elkaar: de tabel plus de 6 x 11 controller-instellingen. Het patroon staat in
  de MIDI Implementation (Part Parameters, "MOD ...", "BEND ...", "CAf ...", "PAf ...", "CC1 ..." en
  "CC2 ..." op 2x 00..0A, 10..1A, 20..2A, 30..3A, 40..4A en 50..5A):
    pitch          -24..+24 semitonen, data 28H..58H (40H = 0); bij BEND alleen 0..+24, data
                   40H..58H, standaard 42H (+2);
    cutoff, amplitude en de LFO-rates   data 00H..7FH, 40H = 0;
    de LFO-dieptes data 00H..7FH, 0 = geen; alleen MOD LFO1 pitch depth is standaard 0AH. }
procedure InitParams;
const
  cSourceName: array[TMc303Source] of string = ('MOD', 'BEND', 'CAf', 'PAf', 'CC1', 'CC2');
  cCtlName: array[TMc303Ctl] of string = (
    'Pitch Control', 'TVF Cutoff Control', 'Amplitude Control', 'LFO1 Rate Control',
    'LFO1 Pitch Depth', 'LFO1 TVF Depth', 'LFO1 TVA Depth', 'LFO2 Rate Control',
    'LFO2 Pitch Depth', 'LFO2 TVF Depth', 'LFO2 TVA Depth');
var
  lId: TMc303ParamId;
  lSource: TMc303Source;
  lCtl: TMc303Ctl;
  lParam: TMc303Param;
begin
  for lId := Low(cBaseParams) to High(cBaseParams) do
    Mc303Params[lId] := cBaseParams[lId];
  for lSource := Low(TMc303Source) to High(TMc303Source) do
    for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
    begin
      lParam.Name := cSourceName[lSource] + ' ' + cCtlName[lCtl];
      lParam.Scope := msPart;
      lParam.Third := 2;
      lParam.Offset := Ord(lSource) * 16 + Ord(lCtl);
      lParam.Min := 0;
      lParam.Max := 127;
      lParam.Default := 0;
      case lCtl of
        ctlPitch:
          if lSource = srcBend then
          begin
            lParam.Min := $40;
            lParam.Max := $58;
            lParam.Default := $42;
          end
          else
          begin
            lParam.Min := $28;
            lParam.Max := $58;
            lParam.Default := $40;
          end;
        ctlCutoff, ctlAmp, ctlLfo1Rate, ctlLfo2Rate:
          lParam.Default := $40;
        ctlLfo1Pitch:
          if lSource = srcMod then
            lParam.Default := $0A;
      end;
      Mc303Params[Mc303CtlParam(lSource, lCtl)] := lParam;
    end;
end;

initialization
  InitParams;

end.
