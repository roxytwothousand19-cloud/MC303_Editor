unit uMc303Tones;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De klanken van de Roland MC-303: de toonlijst (29 banken, 448 tonen) en de 12 ritmesets, met de
  getallen waarmee je ze kiest. Geen MIDI en geen UI.

  Een toon kies je met een bankgetal (CC#00, 64..74 voor de tonen) en een programmanummer (PC, 1..128).
  Per part staat dat als "Tone Number" in twee bytes: [CC#00, PC - 1]. Hier is dat een getal:
    waarde = CC#00 * 128 + (PC - 1)        (de standaard, CC#00 = 64 en PC = 1, is dus 8192)

  De lijst is overgenomen uit de Tone List in de handleiding (pp. 85-89); de ritmesets uit de
  Rhythm set list (pp. 90-93). De tests controleren de tellingen per bank en de structuur. Een paar
  regels in de handleiding lijken drukfouten te bevatten (dubbele of ontbrekende nummers); die zijn
  zo gezet dat de nummering klopt, zie docs\screens-check.md. }

interface

type
  TMc303Tone = record
    Bank: Byte;                  // 1..29, zoals in de lijst
    Pc: Byte;                    // programmanummer 1..128
    Cc0: Byte;                   // bankgetal (CC#00)
    Name: string;
  end;

  TMc303RhythmSet = record
    Pc: Byte;
    Name: string;
  end;

const
  MC303_BANKS = 29;
  MC303_TONES = 448;
  MC303_RHYTHM_SETS = 12;

  Mc303BankName: array[1..MC303_BANKS] of string = (
    'Synthesizer', 'Synth Bass', 'Bass Guitar', 'Synth Stack', 'Synth Pad', 'Strings', 'Voice',
    'Synth FX', 'Noise', 'Piano', 'Organ', 'Chromatic Percussion', 'Bell', 'Guitar',
    'Brass Section', 'Brass/Pipe', 'Ethnic', 'Hit', 'SFX', 'Drum Percussion', 'Metal Percussion',
    'Other Percussion', 'Hi-Hat', 'Cymbal', 'Clap', 'Snare Drum (single)', 'Snare Drum (kit)',
    'Bass Drum (single)', 'Bass Drum (kit)');

  Mc303RhythmSets: array[0..MC303_RHYTHM_SETS - 1] of TMc303RhythmSet = (
    (Pc: 1;  Name: 'TR909 Set'),
    (Pc: 9;  Name: 'TR808&Elec.Set'),
    (Pc: 17; Name: 'CR78&TR606 Set'),
    (Pc: 25; Name: 'Jazz Set'),
    (Pc: 26; Name: 'Brush Set'),
    (Pc: 33; Name: 'Jungle Set'),
    (Pc: 41; Name: 'House Set'),
    (Pc: 49; Name: 'Techno Set1'),
    (Pc: 57; Name: 'Techno Set2'),
    (Pc: 65; Name: 'Techno Set3'),
    (Pc: 73; Name: 'Abstract Set'),
    (Pc: 81; Name: 'HipHop Set'));

  Mc303Tones: array[0..MC303_TONES - 1] of TMc303Tone = (
    (Bank: 1; Pc: 1; Cc0: 64; Name: 'Lead TB 1'),
    (Bank: 1; Pc: 1; Cc0: 65; Name: 'Lead TB 2'),
    (Bank: 1; Pc: 1; Cc0: 66; Name: 'Wow TB'),
    (Bank: 1; Pc: 1; Cc0: 67; Name: 'Lead TB 3'),
    (Bank: 1; Pc: 2; Cc0: 64; Name: 'MG Saw'),
    (Bank: 1; Pc: 2; Cc0: 65; Name: 'Voc.Saw'),
    (Bank: 1; Pc: 2; Cc0: 66; Name: 'Cheese Saw'),
    (Bank: 1; Pc: 2; Cc0: 67; Name: 'Saw Lead'),
    (Bank: 1; Pc: 2; Cc0: 68; Name: 'Calc.Saw'),
    (Bank: 1; Pc: 2; Cc0: 69; Name: 'OB2 Saw 1'),
    (Bank: 1; Pc: 2; Cc0: 70; Name: 'Juno6 Saw'),
    (Bank: 1; Pc: 2; Cc0: 71; Name: 'JP8 Pls.1'),
    (Bank: 1; Pc: 2; Cc0: 72; Name: 'MG Pls.1'),
    (Bank: 1; Pc: 2; Cc0: 73; Name: 'Flicker Pls.'),
    (Bank: 1; Pc: 3; Cc0: 64; Name: 'Tri Lead1'),
    (Bank: 1; Pc: 3; Cc0: 65; Name: 'Tri Lead2'),
    (Bank: 1; Pc: 3; Cc0: 66; Name: 'PR5 Squ.1'),
    (Bank: 1; Pc: 4; Cc0: 64; Name: 'JU2 SubOsc.'),
    (Bank: 1; Pc: 4; Cc0: 65; Name: 'Frog Wave'),
    (Bank: 1; Pc: 5; Cc0: 64; Name: 'Seq.Synth'),
    (Bank: 1; Pc: 5; Cc0: 65; Name: 'Polysynth'),
    (Bank: 1; Pc: 5; Cc0: 66; Name: 'JP8 Pls.2'),
    (Bank: 1; Pc: 5; Cc0: 67; Name: 'JP8 Squ.'),
    (Bank: 1; Pc: 5; Cc0: 68; Name: '260 Pls.90'),
    (Bank: 1; Pc: 5; Cc0: 69; Name: 'Reso.Pls.'),
    (Bank: 1; Pc: 5; Cc0: 70; Name: 'Reso.Stack'),
    (Bank: 1; Pc: 6; Cc0: 64; Name: 'Soft Lead'),
    (Bank: 1; Pc: 6; Cc0: 65; Name: '8DV Saw 1'),
    (Bank: 1; Pc: 6; Cc0: 66; Name: 'PR5 Saw 1'),
    (Bank: 1; Pc: 6; Cc0: 67; Name: 'D50 Saw'),
    (Bank: 1; Pc: 7; Cc0: 64; Name: 'MG Sweep'),
    (Bank: 1; Pc: 7; Cc0: 65; Name: 'Sweep Lead'),
    (Bank: 1; Pc: 7; Cc0: 66; Name: 'Vocorderman'),
    (Bank: 1; Pc: 8; Cc0: 64; Name: '4th Lead 1'),
    (Bank: 1; Pc: 8; Cc0: 65; Name: '4th Lead 2'),
    (Bank: 2; Pc: 9; Cc0: 64; Name: 'Normal TB'),
    (Bank: 2; Pc: 9; Cc0: 65; Name: 'Dist.TB 1'),
    (Bank: 2; Pc: 9; Cc0: 66; Name: 'Dist.TB 2'),
    (Bank: 2; Pc: 9; Cc0: 67; Name: 'Acid TB 1'),
    (Bank: 2; Pc: 9; Cc0: 68; Name: 'Acid TB 2'),
    (Bank: 2; Pc: 9; Cc0: 69; Name: 'Acid TB 3'),
    (Bank: 2; Pc: 9; Cc0: 70; Name: 'Acid TB 4'),
    (Bank: 2; Pc: 10; Cc0: 64; Name: '101 Bass 1'),
    (Bank: 2; Pc: 10; Cc0: 65; Name: '101 Bass 2'),
    (Bank: 2; Pc: 10; Cc0: 66; Name: '101 Bass 3'),
    (Bank: 2; Pc: 10; Cc0: 67; Name: 'House Bass'),
    (Bank: 2; Pc: 10; Cc0: 68; Name: 'Sine Bass'),
    (Bank: 2; Pc: 10; Cc0: 69; Name: 'Dub Bass'),
    (Bank: 2; Pc: 11; Cc0: 64; Name: 'Pizz.Bass'),
    (Bank: 2; Pc: 12; Cc0: 64; Name: 'MG Bass 1'),
    (Bank: 2; Pc: 12; Cc0: 65; Name: 'MG Bass 2'),
    (Bank: 2; Pc: 12; Cc0: 66; Name: 'MG Bass 3'),
    (Bank: 2; Pc: 12; Cc0: 67; Name: 'MG Bass 4'),
    (Bank: 2; Pc: 12; Cc0: 68; Name: 'FM Super Bs'),
    (Bank: 2; Pc: 12; Cc0: 69; Name: 'Cheese Bass'),
    (Bank: 2; Pc: 12; Cc0: 70; Name: 'Syn.SB Bass'),
    (Bank: 2; Pc: 13; Cc0: 64; Name: 'Blip Bass'),
    (Bank: 2; Pc: 13; Cc0: 65; Name: 'KGP Bass'),
    (Bank: 2; Pc: 13; Cc0: 66; Name: 'TBMG Bass 1'),
    (Bank: 2; Pc: 13; Cc0: 67; Name: 'MG Bass5'),
    (Bank: 2; Pc: 13; Cc0: 68; Name: 'JPMG Bass'),
    (Bank: 2; Pc: 13; Cc0: 69; Name: 'Click Bass'),
    (Bank: 2; Pc: 13; Cc0: 70; Name: 'KMP Bass'),
    (Bank: 2; Pc: 13; Cc0: 71; Name: 'Osc.Bass'),
    (Bank: 2; Pc: 14; Cc0: 64; Name: 'Reso.Bass'),
    (Bank: 2; Pc: 14; Cc0: 65; Name: 'Wow MG Bass'),
    (Bank: 2; Pc: 14; Cc0: 66; Name: 'Wow 101 Bass'),
    (Bank: 2; Pc: 14; Cc0: 67; Name: 'Sweep Wow Bass'),
    (Bank: 2; Pc: 14; Cc0: 68; Name: 'MG 5th Bass'),
    (Bank: 2; Pc: 14; Cc0: 69; Name: 'Doom Bass'),
    (Bank: 2; Pc: 14; Cc0: 70; Name: 'Rubber Bass 1'),
    (Bank: 2; Pc: 14; Cc0: 71; Name: 'Rubber Bass 2'),
    (Bank: 2; Pc: 15; Cc0: 64; Name: 'Acid Bass'),
    (Bank: 2; Pc: 15; Cc0: 65; Name: 'Bubble Bass'),
    (Bank: 2; Pc: 16; Cc0: 64; Name: 'Organ Bass'),
    (Bank: 3; Pc: 17; Cc0: 64; Name: 'Ac.Bass 1'),
    (Bank: 3; Pc: 17; Cc0: 65; Name: 'Ac.Bass 2'),
    (Bank: 3; Pc: 18; Cc0: 64; Name: 'Fingered Bs 1'),
    (Bank: 3; Pc: 18; Cc0: 65; Name: 'Fingered Bs 2'),
    (Bank: 3; Pc: 19; Cc0: 64; Name: 'Picked Bass 1'),
    (Bank: 3; Pc: 19; Cc0: 65; Name: 'Dust Pick Bass'),
    (Bank: 3; Pc: 19; Cc0: 66; Name: 'Picked Bass 2'),
    (Bank: 3; Pc: 20; Cc0: 64; Name: 'Fretless Bass'),
    (Bank: 3; Pc: 21; Cc0: 64; Name: 'Slap Bass 1'),
    (Bank: 4; Pc: 22; Cc0: 64; Name: 'Syn.Stack 1'),
    (Bank: 4; Pc: 22; Cc0: 65; Name: 'Oct.Stack'),
    (Bank: 4; Pc: 22; Cc0: 66; Name: 'Syn.Stack 2'),
    (Bank: 4; Pc: 22; Cc0: 67; Name: 'Saw Stack'),
    (Bank: 4; Pc: 23; Cc0: 64; Name: 'Syn.SB 1'),
    (Bank: 4; Pc: 23; Cc0: 65; Name: 'Syn.SB 2'),
    (Bank: 4; Pc: 23; Cc0: 66; Name: 'Brass Perc.'),
    (Bank: 4; Pc: 23; Cc0: 67; Name: 'Dirty SB'),
    (Bank: 5; Pc: 24; Cc0: 64; Name: 'Atmosphere'),
    (Bank: 5; Pc: 24; Cc0: 65; Name: 'Feed Back Wave'),
    (Bank: 5; Pc: 24; Cc0: 66; Name: 'X-MOD'),
    (Bank: 5; Pc: 24; Cc0: 67; Name: 'Pacifica'),
    (Bank: 5; Pc: 24; Cc0: 68; Name: '7th Atom'),
    (Bank: 5; Pc: 24; Cc0: 69; Name: 'Outer Space'),
    (Bank: 5; Pc: 24; Cc0: 70; Name: 'Rev.Atom'),
    (Bank: 5; Pc: 25; Cc0: 64; Name: '2.2 Pad'),
    (Bank: 5; Pc: 25; Cc0: 65; Name: 'Jungle Pad'),
    (Bank: 5; Pc: 25; Cc0: 66; Name: 'Psycho Pad'),
    (Bank: 5; Pc: 25; Cc0: 67; Name: 'Pipe Pad'),
    (Bank: 5; Pc: 25; Cc0: 68; Name: 'Ambient Pad'),
    (Bank: 5; Pc: 25; Cc0: 69; Name: 'Flanger Pad'),
    (Bank: 5; Pc: 26; Cc0: 64; Name: 'Bell Pad'),
    (Bank: 5; Pc: 26; Cc0: 65; Name: '7th Bell Pad'),
    (Bank: 5; Pc: 26; Cc0: 66; Name: 'Fantasia'),
    (Bank: 5; Pc: 26; Cc0: 67; Name: 'Crystal'),
    (Bank: 5; Pc: 26; Cc0: 68; Name: 'Exo.Bell Pad'),
    (Bank: 5; Pc: 26; Cc0: 69; Name: 'Echo Bell'),
    (Bank: 5; Pc: 27; Cc0: 64; Name: 'Warm Pad'),
    (Bank: 5; Pc: 27; Cc0: 65; Name: 'Soundtrack'),
    (Bank: 5; Pc: 27; Cc0: 66; Name: 'Oct.Pad'),
    (Bank: 5; Pc: 27; Cc0: 67; Name: 'OB Str. Pad'),
    (Bank: 5; Pc: 27; Cc0: 68; Name: 'X-MOD Pad'),
    (Bank: 5; Pc: 27; Cc0: 69; Name: 'Sweep Pad 1'),
    (Bank: 5; Pc: 27; Cc0: 70; Name: 'Sweep Pad 2'),
    (Bank: 5; Pc: 27; Cc0: 71; Name: 'OB Soft Pad'),
    (Bank: 5; Pc: 27; Cc0: 72; Name: 'Goblin'),
    (Bank: 5; Pc: 27; Cc0: 73; Name: 'Echo Drops'),
    (Bank: 5; Pc: 28; Cc0: 64; Name: 'Random Pad'),
    (Bank: 5; Pc: 28; Cc0: 65; Name: 'LFO Sweep'),
    (Bank: 5; Pc: 28; Cc0: 66; Name: 'Horror Pad'),
    (Bank: 5; Pc: 28; Cc0: 67; Name: 'Pulse Key Pad'),
    (Bank: 6; Pc: 29; Cc0: 64; Name: 'Real Strings 1'),
    (Bank: 6; Pc: 29; Cc0: 65; Name: 'Real Strings 2'),
    (Bank: 6; Pc: 30; Cc0: 64; Name: 'Auh Strings'),
    (Bank: 6; Pc: 30; Cc0: 65; Name: 'Hi Strings'),
    (Bank: 6; Pc: 30; Cc0: 66; Name: 'Syn.Strings 1'),
    (Bank: 6; Pc: 30; Cc0: 67; Name: 'Syn.Strings 2'),
    (Bank: 6; Pc: 30; Cc0: 68; Name: 'Syn.Strings 3'),
    (Bank: 6; Pc: 31; Cc0: 64; Name: 'Noise Strings'),
    (Bank: 6; Pc: 31; Cc0: 65; Name: 'RND Strings'),
    (Bank: 6; Pc: 31; Cc0: 66; Name: 'LFO Strings'),
    (Bank: 6; Pc: 32; Cc0: 64; Name: 'Slow Strings'),
    (Bank: 6; Pc: 32; Cc0: 65; Name: 'Slow SynStr.'),
    (Bank: 6; Pc: 33; Cc0: 64; Name: 'Pizzicato Str.'),
    (Bank: 7; Pc: 34; Cc0: 64; Name: 'Choir Auhs'),
    (Bank: 7; Pc: 35; Cc0: 64; Name: 'Space Voice'),
    (Bank: 7; Pc: 35; Cc0: 65; Name: 'Sweepvox'),
    (Bank: 7; Pc: 35; Cc0: 66; Name: 'Synthvox 1'),
    (Bank: 7; Pc: 35; Cc0: 67; Name: 'Auh'),
    (Bank: 7; Pc: 35; Cc0: 68; Name: 'Synthvox 2'),
    (Bank: 7; Pc: 35; Cc0: 69; Name: 'Leadvox'),
    (Bank: 7; Pc: 35; Cc0: 70; Name: 'Auh Auh'),
    (Bank: 7; Pc: 35; Cc0: 71; Name: 'Sky Vox'),
    (Bank: 7; Pc: 35; Cc0: 72; Name: 'Auhbient'),
    (Bank: 7; Pc: 35; Cc0: 73; Name: 'Vibravox'),
    (Bank: 7; Pc: 35; Cc0: 74; Name: 'Noisevox'),
    (Bank: 8; Pc: 36; Cc0: 64; Name: 'UFO FX'),
    (Bank: 8; Pc: 36; Cc0: 65; Name: 'Saw in Saw'),
    (Bank: 8; Pc: 36; Cc0: 66; Name: 'Feed Bell'),
    (Bank: 8; Pc: 36; Cc0: 67; Name: 'Abduction'),
    (Bank: 8; Pc: 36; Cc0: 68; Name: 'Loop Sweep'),
    (Bank: 8; Pc: 36; Cc0: 69; Name: 'UP FX'),
    (Bank: 8; Pc: 36; Cc0: 70; Name: 'Robocorder'),
    (Bank: 8; Pc: 36; Cc0: 71; Name: 'Noise Grow'),
    (Bank: 8; Pc: 37; Cc0: 64; Name: 'LFO Techno'),
    (Bank: 8; Pc: 37; Cc0: 65; Name: 'Calculating'),
    (Bank: 8; Pc: 37; Cc0: 66; Name: 'Emergency!'),
    (Bank: 8; Pc: 37; Cc0: 67; Name: 'FX Beats'),
    (Bank: 8; Pc: 37; Cc0: 68; Name: 'Analog FX'),
    (Bank: 8; Pc: 37; Cc0: 69; Name: 'Transformer'),
    (Bank: 8; Pc: 37; Cc0: 70; Name: 'Dusty Scratch'),
    (Bank: 8; Pc: 37; Cc0: 71; Name: 'Space Worms'),
    (Bank: 8; Pc: 37; Cc0: 72; Name: 'Winky FX'),
    (Bank: 9; Pc: 38; Cc0: 64; Name: 'PR5 Noise1'),
    (Bank: 9; Pc: 38; Cc0: 65; Name: 'PR5 Noise2'),
    (Bank: 9; Pc: 38; Cc0: 66; Name: 'Pink Noise'),
    (Bank: 9; Pc: 38; Cc0: 67; Name: 'White Noise'),
    (Bank: 9; Pc: 39; Cc0: 64; Name: 'Bomb Wind'),
    (Bank: 9; Pc: 39; Cc0: 65; Name: 'Syn.Wind'),
    (Bank: 9; Pc: 39; Cc0: 66; Name: 'Vinyl Noise'),
    (Bank: 9; Pc: 39; Cc0: 67; Name: 'Noise Snare'),
    (Bank: 9; Pc: 40; Cc0: 64; Name: 'Explosion'),
    (Bank: 9; Pc: 40; Cc0: 65; Name: 'Pink Bomb'),
    (Bank: 10; Pc: 41; Cc0: 64; Name: 'Ac.Piano'),
    (Bank: 10; Pc: 41; Cc0: 65; Name: 'Bright Piano'),
    (Bank: 10; Pc: 42; Cc0: 64; Name: 'E.Piano 1'),
    (Bank: 10; Pc: 42; Cc0: 65; Name: 'E.Piano 2'),
    (Bank: 10; Pc: 42; Cc0: 66; Name: 'E.Piano 3'),
    (Bank: 10; Pc: 42; Cc0: 67; Name: 'E.Piano 4'),
    (Bank: 10; Pc: 43; Cc0: 64; Name: 'Org.E.Piano'),
    (Bank: 10; Pc: 43; Cc0: 65; Name: 'Noise Piano'),
    (Bank: 10; Pc: 44; Cc0: 64; Name: 'Clav.'),
    (Bank: 10; Pc: 44; Cc0: 65; Name: 'Ana.Clav.'),
    (Bank: 10; Pc: 44; Cc0: 66; Name: 'Digi.Clav.'),
    (Bank: 11; Pc: 45; Cc0: 64; Name: 'Organ 1'),
    (Bank: 11; Pc: 45; Cc0: 65; Name: 'Lp-Hp Organ'),
    (Bank: 11; Pc: 46; Cc0: 64; Name: 'Organ 2'),
    (Bank: 11; Pc: 46; Cc0: 65; Name: 'Percsv Organ'),
    (Bank: 11; Pc: 47; Cc0: 64; Name: 'Slow Organ'),
    (Bank: 11; Pc: 48; Cc0: 64; Name: 'Smokey Org.Chrd'),
    (Bank: 11; Pc: 48; Cc0: 65; Name: 'Organ Chord'),
    (Bank: 11; Pc: 49; Cc0: 64; Name: '''60s Organ'),
    (Bank: 11; Pc: 50; Cc0: 64; Name: 'Dist.Organ'),
    (Bank: 11; Pc: 51; Cc0: 64; Name: 'Church Org.1'),
    (Bank: 11; Pc: 52; Cc0: 64; Name: 'Organ Loop'),
    (Bank: 11; Pc: 52; Cc0: 65; Name: 'LF-Organ'),
    (Bank: 12; Pc: 53; Cc0: 64; Name: 'Glockenspiel'),
    (Bank: 12; Pc: 53; Cc0: 65; Name: 'Vibraphone'),
    (Bank: 12; Pc: 53; Cc0: 66; Name: 'Beat Glocken'),
    (Bank: 12; Pc: 53; Cc0: 67; Name: 'Marimba'),
    (Bank: 12; Pc: 54; Cc0: 64; Name: 'Timpani'),
    (Bank: 12; Pc: 54; Cc0: 65; Name: 'Steel Drums'),
    (Bank: 12; Pc: 55; Cc0: 64; Name: 'Sqr.Perc.'),
    (Bank: 12; Pc: 55; Cc0: 65; Name: 'Juno Bell'),
    (Bank: 12; Pc: 55; Cc0: 66; Name: 'MG Perc'),
    (Bank: 12; Pc: 55; Cc0: 67; Name: 'Perc.Glass'),
    (Bank: 13; Pc: 56; Cc0: 64; Name: 'Tubular-bell'),
    (Bank: 13; Pc: 56; Cc0: 65; Name: 'Vib. Bell'),
    (Bank: 13; Pc: 57; Cc0: 64; Name: '7th Bells'),
    (Bank: 13; Pc: 57; Cc0: 65; Name: 'Ring Bell'),
    (Bank: 13; Pc: 57; Cc0: 66; Name: 'Digi.Bell 1'),
    (Bank: 13; Pc: 57; Cc0: 67; Name: 'Ring Mod.'),
    (Bank: 13; Pc: 57; Cc0: 68; Name: 'Digi.Bell 2'),
    (Bank: 13; Pc: 57; Cc0: 69; Name: 'Dirty Bell 1'),
    (Bank: 13; Pc: 57; Cc0: 70; Name: 'Dirty Bell 2'),
    (Bank: 13; Pc: 57; Cc0: 71; Name: 'Digi.Bell 3'),
    (Bank: 14; Pc: 58; Cc0: 64; Name: 'Steel Str.Gt.'),
    (Bank: 14; Pc: 58; Cc0: 65; Name: '12str.Guitar'),
    (Bank: 14; Pc: 59; Cc0: 64; Name: 'Jazz Guitar'),
    (Bank: 14; Pc: 59; Cc0: 65; Name: 'Clean Guitar'),
    (Bank: 14; Pc: 59; Cc0: 66; Name: 'Distortion Gt.'),
    (Bank: 14; Pc: 59; Cc0: 67; Name: 'Gt.Harmonics'),
    (Bank: 14; Pc: 60; Cc0: 64; Name: 'Acid Guitar 1'),
    (Bank: 14; Pc: 60; Cc0: 65; Name: 'Acid Guitar 2'),
    (Bank: 14; Pc: 60; Cc0: 66; Name: 'Jazz Steel Guitar'),
    (Bank: 14; Pc: 60; Cc0: 67; Name: 'Sitar Guitar'),
    (Bank: 14; Pc: 60; Cc0: 68; Name: 'Wah Guitar'),
    (Bank: 15; Pc: 62; Cc0: 64; Name: 'Brass 1'),
    (Bank: 15; Pc: 62; Cc0: 65; Name: 'Bright Brass 1'),
    (Bank: 15; Pc: 62; Cc0: 66; Name: 'Bright Brass 2'),
    (Bank: 15; Pc: 63; Cc0: 64; Name: 'Brass&Strings'),
    (Bank: 15; Pc: 63; Cc0: 65; Name: 'SB Brass Sect.'),
    (Bank: 15; Pc: 63; Cc0: 66; Name: 'ST Brass Sect.'),
    (Bank: 15; Pc: 64; Cc0: 64; Name: 'OB Brass'),
    (Bank: 15; Pc: 64; Cc0: 65; Name: 'Hybrid Brs.'),
    (Bank: 15; Pc: 65; Cc0: 64; Name: '4th Brass'),
    (Bank: 16; Pc: 66; Cc0: 64; Name: 'Synth Brass 1'),
    (Bank: 16; Pc: 66; Cc0: 65; Name: 'Synth Brass 2'),
    (Bank: 16; Pc: 66; Cc0: 66; Name: 'Bright Syn.Brs 1'),
    (Bank: 16; Pc: 66; Cc0: 67; Name: 'Bright Syn.Brs 2'),
    (Bank: 16; Pc: 66; Cc0: 68; Name: 'Warm Brass 1'),
    (Bank: 16; Pc: 66; Cc0: 69; Name: 'Stack Brass 1'),
    (Bank: 16; Pc: 66; Cc0: 70; Name: 'Warm Brass 2'),
    (Bank: 16; Pc: 66; Cc0: 71; Name: 'Strings Brass'),
    (Bank: 16; Pc: 66; Cc0: 72; Name: 'Warm Brass 3'),
    (Bank: 16; Pc: 66; Cc0: 73; Name: 'Stack Brass 2'),
    (Bank: 16; Pc: 67; Cc0: 64; Name: 'Trumpet'),
    (Bank: 16; Pc: 67; Cc0: 65; Name: 'Muted Trumpet'),
    (Bank: 16; Pc: 67; Cc0: 66; Name: 'Sax&Trumpet'),
    (Bank: 16; Pc: 68; Cc0: 64; Name: 'Alto Sax'),
    (Bank: 16; Pc: 68; Cc0: 65; Name: 'Baritone Sax'),
    (Bank: 16; Pc: 68; Cc0: 66; Name: 'Bright Sax'),
    (Bank: 16; Pc: 69; Cc0: 64; Name: 'Flute'),
    (Bank: 16; Pc: 70; Cc0: 64; Name: 'Pan Flute'),
    (Bank: 16; Pc: 70; Cc0: 65; Name: 'Afro Flute'),
    (Bank: 16; Pc: 70; Cc0: 66; Name: 'Pipe Lead 1'),
    (Bank: 16; Pc: 70; Cc0: 67; Name: 'Pipe Lead 2'),
    (Bank: 16; Pc: 71; Cc0: 64; Name: 'Shakuhachi'),
    (Bank: 17; Pc: 72; Cc0: 64; Name: 'Sitar 1'),
    (Bank: 17; Pc: 72; Cc0: 65; Name: 'Sitar 2'),
    (Bank: 17; Pc: 73; Cc0: 64; Name: 'Kalimba'),
    (Bank: 17; Pc: 74; Cc0: 64; Name: 'Bagpipe'),
    (Bank: 18; Pc: 76; Cc0: 64; Name: 'MG Blip 1'),
    (Bank: 18; Pc: 76; Cc0: 65; Name: 'Rev.Blip'),
    (Bank: 18; Pc: 76; Cc0: 66; Name: 'MG Blip 2'),
    (Bank: 18; Pc: 76; Cc0: 67; Name: 'Syn.Perc'),
    (Bank: 18; Pc: 76; Cc0: 68; Name: 'Powa'),
    (Bank: 18; Pc: 76; Cc0: 69; Name: 'Douby'),
    (Bank: 18; Pc: 76; Cc0: 70; Name: 'P-Mod Perc'),
    (Bank: 18; Pc: 77; Cc0: 64; Name: 'Bam Hit'),
    (Bank: 18; Pc: 77; Cc0: 65; Name: 'Bit Hit'),
    (Bank: 18; Pc: 77; Cc0: 66; Name: 'Orch. Hit'),
    (Bank: 18; Pc: 77; Cc0: 67; Name: 'BF Hit'),
    (Bank: 18; Pc: 77; Cc0: 68; Name: 'Organ Hit'),
    (Bank: 18; Pc: 77; Cc0: 69; Name: 'Bim Hit'),
    (Bank: 18; Pc: 77; Cc0: 70; Name: 'Dist.Hit'),
    (Bank: 18; Pc: 77; Cc0: 71; Name: 'Brass Fall'),
    (Bank: 18; Pc: 77; Cc0: 72; Name: 'Strings Hit'),
    (Bank: 18; Pc: 77; Cc0: 73; Name: 'Space Frog'),
    (Bank: 18; Pc: 78; Cc0: 64; Name: 'Hoo!'),
    (Bank: 18; Pc: 78; Cc0: 65; Name: 'Ha!'),
    (Bank: 18; Pc: 78; Cc0: 66; Name: 'Afro Feet'),
    (Bank: 18; Pc: 78; Cc0: 67; Name: 'Breath 3'),
    (Bank: 18; Pc: 79; Cc0: 64; Name: 'Scratch Rwnd'),
    (Bank: 18; Pc: 79; Cc0: 65; Name: 'Scratch Push'),
    (Bank: 18; Pc: 79; Cc0: 66; Name: 'Scratch Pull'),
    (Bank: 18; Pc: 80; Cc0: 64; Name: 'Tape Rewind'),
    (Bank: 18; Pc: 80; Cc0: 65; Name: 'Vinyl Stop'),
    (Bank: 19; Pc: 81; Cc0: 64; Name: 'Starship'),
    (Bank: 19; Pc: 81; Cc0: 65; Name: 'Burst Noise'),
    (Bank: 19; Pc: 81; Cc0: 66; Name: 'Laser-gun'),
    (Bank: 19; Pc: 82; Cc0: 64; Name: 'Seashore'),
    (Bank: 19; Pc: 82; Cc0: 65; Name: 'Rain'),
    (Bank: 19; Pc: 82; Cc0: 66; Name: 'Thunder'),
    (Bank: 19; Pc: 82; Cc0: 67; Name: 'Wind'),
    (Bank: 19; Pc: 82; Cc0: 68; Name: 'Stream'),
    (Bank: 19; Pc: 82; Cc0: 69; Name: 'Bubble'),
    (Bank: 19; Pc: 83; Cc0: 64; Name: 'Bird'),
    (Bank: 19; Pc: 83; Cc0: 65; Name: 'Low Bird'),
    (Bank: 19; Pc: 84; Cc0: 64; Name: 'Telephone'),
    (Bank: 19; Pc: 84; Cc0: 65; Name: 'Gun Shot'),
    (Bank: 19; Pc: 84; Cc0: 66; Name: 'Machine-gun'),
    (Bank: 19; Pc: 85; Cc0: 64; Name: 'Car-Pass'),
    (Bank: 19; Pc: 85; Cc0: 65; Name: 'Car-Crash'),
    (Bank: 19; Pc: 85; Cc0: 66; Name: 'Siren'),
    (Bank: 19; Pc: 85; Cc0: 67; Name: 'Jetplane'),
    (Bank: 19; Pc: 85; Cc0: 68; Name: 'Helicopter'),
    (Bank: 19; Pc: 86; Cc0: 64; Name: 'Laughing'),
    (Bank: 19; Pc: 86; Cc0: 65; Name: 'Screaming'),
    (Bank: 19; Pc: 86; Cc0: 66; Name: 'Punch'),
    (Bank: 19; Pc: 86; Cc0: 67; Name: 'Heart Beat'),
    (Bank: 19; Pc: 86; Cc0: 68; Name: 'Applause'),
    (Bank: 20; Pc: 87; Cc0: 64; Name: '909 Tom'),
    (Bank: 20; Pc: 87; Cc0: 65; Name: 'Synth Tom'),
    (Bank: 20; Pc: 87; Cc0: 66; Name: '808 Tom'),
    (Bank: 20; Pc: 87; Cc0: 67; Name: 'Elec. Tom'),
    (Bank: 20; Pc: 87; Cc0: 68; Name: 'Ac.Tom'),
    (Bank: 20; Pc: 87; Cc0: 69; Name: '78 Tom'),
    (Bank: 20; Pc: 88; Cc0: 64; Name: 'Hi Bongo Mute'),
    (Bank: 20; Pc: 88; Cc0: 65; Name: 'Hi Bongo Open'),
    (Bank: 20; Pc: 88; Cc0: 66; Name: 'Lo Bongo Mute'),
    (Bank: 20; Pc: 88; Cc0: 67; Name: 'Lo Bongo Open'),
    (Bank: 20; Pc: 89; Cc0: 64; Name: 'Hi Conga Slap'),
    (Bank: 20; Pc: 89; Cc0: 65; Name: 'Hi Conga Mute'),
    (Bank: 20; Pc: 89; Cc0: 66; Name: 'Hi Conga Open'),
    (Bank: 20; Pc: 89; Cc0: 67; Name: 'Lo Conga Mute'),
    (Bank: 20; Pc: 89; Cc0: 68; Name: 'Lo Conga Open'),
    (Bank: 20; Pc: 89; Cc0: 69; Name: '808 Conga'),
    (Bank: 20; Pc: 90; Cc0: 64; Name: 'Mute Surdo'),
    (Bank: 20; Pc: 90; Cc0: 65; Name: 'Open Surdo'),
    (Bank: 20; Pc: 91; Cc0: 64; Name: 'Open Pandeiro'),
    (Bank: 20; Pc: 91; Cc0: 65; Name: 'Mute Pandeiro'),
    (Bank: 20; Pc: 92; Cc0: 64; Name: 'Mute Cuica'),
    (Bank: 20; Pc: 92; Cc0: 65; Name: 'Open Cuica'),
    (Bank: 20; Pc: 93; Cc0: 64; Name: 'Timbale'),
    (Bank: 20; Pc: 94; Cc0: 64; Name: 'Tablabaya'),
    (Bank: 20; Pc: 94; Cc0: 65; Name: 'Udo'),
    (Bank: 20; Pc: 95; Cc0: 64; Name: 'Latin Menu'),
    (Bank: 21; Pc: 96; Cc0: 64; Name: 'Jungle Tamb.'),
    (Bank: 21; Pc: 96; Cc0: 65; Name: 'Tambourine'),
    (Bank: 21; Pc: 96; Cc0: 66; Name: 'Hit Tamb.'),
    (Bank: 21; Pc: 96; Cc0: 67; Name: 'Shake Tamb.'),
    (Bank: 21; Pc: 96; Cc0: 68; Name: '78 Tamb.'),
    (Bank: 21; Pc: 97; Cc0: 64; Name: 'Cowbell'),
    (Bank: 21; Pc: 97; Cc0: 65; Name: '808 Cowbell'),
    (Bank: 21; Pc: 97; Cc0: 66; Name: '78 Cowbell'),
    (Bank: 21; Pc: 98; Cc0: 64; Name: 'Mute Triangle'),
    (Bank: 21; Pc: 98; Cc0: 65; Name: 'Open Triangle'),
    (Bank: 21; Pc: 99; Cc0: 64; Name: 'Agogo'),
    (Bank: 21; Pc: 99; Cc0: 65; Name: '78 Metal Beat'),
    (Bank: 21; Pc: 100; Cc0: 64; Name: 'Jingle Bell'),
    (Bank: 21; Pc: 100; Cc0: 65; Name: 'Bell Tree'),
    (Bank: 21; Pc: 100; Cc0: 66; Name: 'Wind-chime'),
    (Bank: 22; Pc: 101; Cc0: 64; Name: 'Maracas'),
    (Bank: 22; Pc: 101; Cc0: 65; Name: '808 Maracas'),
    (Bank: 22; Pc: 102; Cc0: 64; Name: 'Cabasa Up'),
    (Bank: 22; Pc: 102; Cc0: 65; Name: 'Cabasa Down'),
    (Bank: 22; Pc: 103; Cc0: 64; Name: '626 Shaker'),
    (Bank: 22; Pc: 104; Cc0: 64; Name: 'Short Whistle'),
    (Bank: 22; Pc: 104; Cc0: 65; Name: 'Long Whistle'),
    (Bank: 22; Pc: 105; Cc0: 64; Name: 'Short Guiro'),
    (Bank: 22; Pc: 105; Cc0: 65; Name: 'Long Guiro'),
    (Bank: 22; Pc: 105; Cc0: 66; Name: '78 Guiro'),
    (Bank: 22; Pc: 106; Cc0: 64; Name: 'Click Noise'),
    (Bank: 22; Pc: 107; Cc0: 64; Name: '909 Rim Shot'),
    (Bank: 22; Pc: 107; Cc0: 65; Name: '808 Rim Shot'),
    (Bank: 22; Pc: 107; Cc0: 66; Name: 'Rim Shot'),
    (Bank: 22; Pc: 108; Cc0: 64; Name: 'Hyoshigi'),
    (Bank: 22; Pc: 108; Cc0: 65; Name: 'Claves'),
    (Bank: 22; Pc: 108; Cc0: 66; Name: '808 Claves'),
    (Bank: 22; Pc: 108; Cc0: 67; Name: 'Wood Block'),
    (Bank: 22; Pc: 109; Cc0: 64; Name: 'Vibra-slap'),
    (Bank: 23; Pc: 110; Cc0: 64; Name: 'Real CH 1'),
    (Bank: 23; Pc: 110; Cc0: 65; Name: 'Real PH 1'),
    (Bank: 23; Pc: 110; Cc0: 66; Name: 'Real OH 1'),
    (Bank: 23; Pc: 110; Cc0: 67; Name: 'Room CH'),
    (Bank: 23; Pc: 110; Cc0: 68; Name: 'Room OH'),
    (Bank: 23; Pc: 110; Cc0: 69; Name: 'Real CH 2'),
    (Bank: 23; Pc: 110; Cc0: 70; Name: 'Real PH 2'),
    (Bank: 23; Pc: 110; Cc0: 71; Name: 'Real OH 2'),
    (Bank: 23; Pc: 111; Cc0: 64; Name: '808 CH'),
    (Bank: 23; Pc: 111; Cc0: 65; Name: '808 OH'),
    (Bank: 23; Pc: 111; Cc0: 66; Name: '78 CH'),
    (Bank: 23; Pc: 111; Cc0: 67; Name: '78 OH'),
    (Bank: 23; Pc: 111; Cc0: 68; Name: '707 CH'),
    (Bank: 23; Pc: 111; Cc0: 69; Name: '707 OH'),
    (Bank: 23; Pc: 111; Cc0: 70; Name: '606 CH'),
    (Bank: 23; Pc: 111; Cc0: 71; Name: '909 CH 1'),
    (Bank: 23; Pc: 111; Cc0: 72; Name: '909 CH 2'),
    (Bank: 23; Pc: 111; Cc0: 73; Name: '909 OH'),
    (Bank: 23; Pc: 111; Cc0: 74; Name: '909 Dist.OH'),
    (Bank: 24; Pc: 112; Cc0: 64; Name: '909 Crash'),
    (Bank: 24; Pc: 112; Cc0: 65; Name: '808 Cymbal'),
    (Bank: 24; Pc: 113; Cc0: 64; Name: '909 Ride Cym.'),
    (Bank: 24; Pc: 113; Cc0: 65; Name: 'Ride Cymbal'),
    (Bank: 24; Pc: 114; Cc0: 64; Name: 'Ride Bell'),
    (Bank: 24; Pc: 115; Cc0: 64; Name: 'Asian Gong'),
    (Bank: 24; Pc: 116; Cc0: 64; Name: 'Reverse Cymbal'),
    (Bank: 25; Pc: 117; Cc0: 64; Name: '808 Clap'),
    (Bank: 25; Pc: 117; Cc0: 65; Name: 'Finger Snap'),
    (Bank: 25; Pc: 117; Cc0: 66; Name: 'Hip Clap'),
    (Bank: 25; Pc: 118; Cc0: 64; Name: 'Shake & Light Clap'),
    (Bank: 25; Pc: 118; Cc0: 65; Name: 'Rap & Real Clap'),
    (Bank: 25; Pc: 118; Cc0: 66; Name: '909 & Hard Clap'),
    (Bank: 25; Pc: 118; Cc0: 67; Name: 'HC2 & 707 Clap'),
    (Bank: 26; Pc: 119; Cc0: 64; Name: 'Funky Ghost'),
    (Bank: 26; Pc: 119; Cc0: 65; Name: 'Clap SD'),
    (Bank: 26; Pc: 119; Cc0: 66; Name: 'Fat SD'),
    (Bank: 26; Pc: 119; Cc0: 67; Name: 'Tight SD'),
    (Bank: 26; Pc: 120; Cc0: 64; Name: '909 SD'),
    (Bank: 26; Pc: 120; Cc0: 65; Name: '808 SD'),
    (Bank: 26; Pc: 120; Cc0: 66; Name: 'Elec. SD'),
    (Bank: 26; Pc: 120; Cc0: 67; Name: '80809 SD'),
    (Bank: 26; Pc: 120; Cc0: 68; Name: 'Slap'),
    (Bank: 26; Pc: 120; Cc0: 69; Name: 'Blip SD'),
    (Bank: 27; Pc: 121; Cc0: 64; Name: 'Rim SD Kit'),
    (Bank: 27; Pc: 121; Cc0: 65; Name: 'Jngl.SD Kit 1'),
    (Bank: 27; Pc: 121; Cc0: 66; Name: 'Jngl.SD Kit 2'),
    (Bank: 27; Pc: 121; Cc0: 67; Name: 'Mute SD Kit'),
    (Bank: 27; Pc: 121; Cc0: 68; Name: 'Funky SD Kit'),
    (Bank: 27; Pc: 121; Cc0: 69; Name: 'Rap SD Kit'),
    (Bank: 27; Pc: 121; Cc0: 70; Name: 'Dry SD Kit'),
    (Bank: 27; Pc: 122; Cc0: 64; Name: 'Brush Tap'),
    (Bank: 27; Pc: 122; Cc0: 65; Name: 'Brush Slap'),
    (Bank: 27; Pc: 122; Cc0: 66; Name: 'Brush Swirl'),
    (Bank: 27; Pc: 123; Cc0: 64; Name: '909 SD Kit'),
    (Bank: 27; Pc: 123; Cc0: 65; Name: '808 SD Kit 1'),
    (Bank: 27; Pc: 123; Cc0: 66; Name: 'Hyper SD Kit'),
    (Bank: 27; Pc: 123; Cc0: 67; Name: 'FX SD Kit'),
    (Bank: 27; Pc: 123; Cc0: 68; Name: '808 SD Kit 2'),
    (Bank: 27; Pc: 123; Cc0: 69; Name: '606 SD Kit'),
    (Bank: 28; Pc: 125; Cc0: 64; Name: 'Blip BD'),
    (Bank: 28; Pc: 125; Cc0: 65; Name: 'Cave BD'),
    (Bank: 28; Pc: 125; Cc0: 66; Name: '808 BD 1'),
    (Bank: 28; Pc: 125; Cc0: 67; Name: '808 BD 2'),
    (Bank: 28; Pc: 125; Cc0: 68; Name: 'Elec.BD'),
    (Bank: 28; Pc: 125; Cc0: 69; Name: 'Afro Feet BD'),
    (Bank: 29; Pc: 127; Cc0: 64; Name: 'Dist.BD Kit'),
    (Bank: 29; Pc: 127; Cc0: 65; Name: 'Jngl.BD Kit'),
    (Bank: 29; Pc: 127; Cc0: 66; Name: '909 BD Kit 1'),
    (Bank: 29; Pc: 127; Cc0: 67; Name: '909 BD Kit 2'),
    (Bank: 29; Pc: 127; Cc0: 68; Name: '909 BD Kit 3'),
    (Bank: 29; Pc: 127; Cc0: 69; Name: 'Dry BD Kit'),
    (Bank: 29; Pc: 127; Cc0: 70; Name: '606 BD Kit')
  );

{ De waarde van een toon uit zijn bankgetal en programmanummer, en terug. }
function Mc303ToneValue(ACc0, APc: Integer): Integer;
function Mc303ToneCc0(AValue: Integer): Integer;
function Mc303TonePc(AValue: Integer): Integer;

{ De naam van de toon met dit bankgetal en programmanummer, of '' als die er niet is. }
function Mc303ToneName(ACc0, APc: Integer): string;

{ De naam van de ritmeset met dit programmanummer, of ''. }
function Mc303RhythmSetName(APc: Integer): string;

{ De tekst voor een toonwaarde: de naam, of bij een ritmepart de naam van de ritmeset. Is er geen
  naam, dan staat er "CC0 n / PC n". }
function Mc303ToneText(AValue: Integer; ARhythm: Boolean): string;

{ De naam van een MIDI-noot zoals Roland die schrijft: 36 = C2 (de bass drum), 60 = C4, 0 = C-1, 127 =
  G9. Buiten 0..127 is het ''. }
function Mc303NoteName(ANote: Integer): string;

implementation

uses
{$IFnDEF FPC}
  System.SysUtils;
{$ELSE}
  SysUtils;
{$ENDIF}

function Mc303ToneValue(ACc0, APc: Integer): Integer;
begin
  Result := ACc0 * 128 + (APc - 1);
end;

function Mc303ToneCc0(AValue: Integer): Integer;
begin
  Result := (AValue shr 7) and $7F;
end;

function Mc303TonePc(AValue: Integer): Integer;
begin
  Result := (AValue and $7F) + 1;
end;

function Mc303ToneName(ACc0, APc: Integer): string;
var
  i: Integer;
begin
  Result := '';
  for i := Low(Mc303Tones) to High(Mc303Tones) do
    if (Mc303Tones[i].Cc0 = ACc0) and (Mc303Tones[i].Pc = APc) then
      Exit(Mc303Tones[i].Name);
end;

function Mc303RhythmSetName(APc: Integer): string;
var
  i: Integer;
begin
  Result := '';
  for i := Low(Mc303RhythmSets) to High(Mc303RhythmSets) do
    if Mc303RhythmSets[i].Pc = APc then
      Exit(Mc303RhythmSets[i].Name);
end;

function Mc303ToneText(AValue: Integer; ARhythm: Boolean): string;
var
  lCc0, lPc: Integer;
begin
  lCc0 := Mc303ToneCc0(AValue);
  lPc := Mc303TonePc(AValue);
  if ARhythm then
    Result := Mc303RhythmSetName(lPc)
  else
    Result := Mc303ToneName(lCc0, lPc);
  if Result = '' then
    Result := Format('CC0 %d / PC %d', [lCc0, lPc]);
end;

function Mc303NoteName(ANote: Integer): string;
const
  cNames: array[0..11] of string = ('C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B');
begin
  if (ANote < 0) or (ANote > 127) then
    Exit('');
  Result := cNames[ANote mod 12] + IntToStr(ANote div 12 - 1);
end;

end.
