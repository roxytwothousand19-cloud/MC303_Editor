program TestDrums;

{$mode objfpc}{$H+}
{$APPTYPE CONSOLE}

{ Controleert de namen van de geluiden van de ritmesets (uMc303Drums): de structuur (elke noot van
  11 t/m 118 heeft in elke set een naam, noot 119 niet), de Mute-groepen en een aantal namen die in de
  Rhythm set list (blz. 90-93) goed te lezen waren. Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -FE..\.build -FU..\.build TestDrums.pas }

uses
  SysUtils, uMc303Tones, uMc303Drums;

var
  gFails: Integer = 0;
  gChecks: Integer = 0;

procedure Check(const AName, AExpected, AActual: string);
begin
  Inc(gChecks);
  if AExpected <> AActual then
  begin
    Inc(gFails);
    WriteLn('FOUT  ', AName);
    WriteLn('  verwacht: ', AExpected);
    WriteLn('  gekregen: ', AActual);
  end;
end;

var
  lSet, lNote, lEmpty, lSame: Integer;
begin
  Check('de ritmesets zijn er 12', '12', IntToStr(MC303_RHYTHM_SETS));

  // elke noot van 11 t/m 118 heeft in elke set een naam
  lEmpty := 0;
  for lSet := 0 to 11 do
    for lNote := MC303_DRUM_FIRST_NOTE to 118 do
      if Mc303DrumSoundName(lSet, lNote) = '' then
        Inc(lEmpty);
  Check('geen lege namen van noot 11 t/m 118', '0', IntToStr(lEmpty));
  lEmpty := 0;
  for lSet := 0 to 11 do
    if Mc303DrumSoundName(lSet, 119) = '' then Inc(lEmpty);
  Check('noot 119 heeft in geen enkele set een geluid', '12', IntToStr(lEmpty));
  Check('buiten het bereik is leeg (10)', '', Mc303DrumSoundName(0, 10));
  Check('buiten het bereik is leeg (120)', '', Mc303DrumSoundName(0, 120));
  Check('een onbekende set is leeg', '', Mc303DrumSoundName(12, 36));
  Check('een negatieve set is leeg', '', Mc303DrumSoundName(-1, 36));

  // de sets verschillen van elkaar (niet overal dezelfde kolom)
  lSame := 0;
  for lNote := 11 to 118 do
    if Mc303DrumSoundName(0, lNote) = Mc303DrumSoundName(11, lNote) then Inc(lSame);
  Check('TR909 en HipHop verschillen op meer dan 20 noten', 'True', BoolToStr(lSame < 108 - 20, True));

  // een aantal bekende geluiden
  Check('TR909 noot 11', '909 SD 1', Mc303DrumSoundName(0, 11));
  Check('TR909 noot 36 (bass drum)', '909 BD 1', Mc303DrumSoundName(0, 36));
  Check('TR909 noot 42 (closed hi-hat)', '909 CH', Mc303DrumSoundName(0, 42));
  Check('TR909 noot 46 (open hi-hat)', '909 OH', Mc303DrumSoundName(0, 46));
  Check('TR909 noot 49 (crash)', '909 Crash 1', Mc303DrumSoundName(0, 49));
  Check('TR909 noot 51 (ride)', '909 Ride', Mc303DrumSoundName(0, 51));
  Check('TR909 noot 59', 'Ride Cymbal', Mc303DrumSoundName(0, 59));
  Check('TR808 noot 56', '808 Cowbell', Mc303DrumSoundName(1, 56));
  Check('Jazz noot 52', 'Rev.Cymbal', Mc303DrumSoundName(3, 52));
  Check('Jungle noot 12', 'Bamboo Stk.', Mc303DrumSoundName(5, 12));
  Check('Jungle noot 19', 'Heart Beat', Mc303DrumSoundName(5, 19));
  Check('House noot 73', 'Mute Surdo', Mc303DrumSoundName(6, 73));
  Check('House noot 74', 'Open Surdo', Mc303DrumSoundName(6, 74));
  Check('Techno 1 noot 35', 'Afro Feet Kick', Mc303DrumSoundName(7, 35));
  Check('HipHop noot 16', 'Shake Clap', Mc303DrumSoundName(11, 16));
  Check('TR909 noot 83', 'Oche.Hit', Mc303DrumSoundName(0, 83));
  Check('TR909 noot 91', 'MG Blip 1', Mc303DrumSoundName(0, 91));
  Check('Jazz noot 91', 'MG Blip', Mc303DrumSoundName(3, 91));
  Check('TR909 noot 86', 'Dist.Hit', Mc303DrumSoundName(0, 86));
  Check('HipHop noot 86', 'Dist Hit', Mc303DrumSoundName(11, 86));
  Check('noot 105 in elke set', 'Helicopter', Mc303DrumSoundName(8, 105));
  Check('noot 118 in elke set', 'Explosion', Mc303DrumSoundName(11, 118));

  // de Mute-groepen
  Check('noot 11 is SD', 'SD', Mc303DrumGroupName(11));
  Check('noot 16 is CLP', 'CLP', Mc303DrumGroupName(16));
  Check('noot 17 is BD', 'BD', Mc303DrumGroupName(17));
  Check('noot 24 is BD', 'BD', Mc303DrumGroupName(24));
  Check('noot 25 is TOM/PERC', 'TOM/PERC', Mc303DrumGroupName(25));
  Check('noot 30 is HH', 'HH', Mc303DrumGroupName(30));
  Check('noot 36 is BD', 'BD', Mc303DrumGroupName(36));
  Check('noot 38 is SD', 'SD', Mc303DrumGroupName(38));
  Check('noot 39 is CLP', 'CLP', Mc303DrumGroupName(39));
  Check('noot 42 is HH', 'HH', Mc303DrumGroupName(42));
  Check('noot 49 is CYM', 'CYM', Mc303DrumGroupName(49));
  Check('noot 56 is TOM/PERC', 'TOM/PERC', Mc303DrumGroupName(56));
  Check('noot 60 is TOM/PERC', 'TOM/PERC', Mc303DrumGroupName(60));
  Check('noot 82 is TOM/PERC', 'TOM/PERC', Mc303DrumGroupName(82));
  Check('noot 83 is HIT', 'HIT', Mc303DrumGroupName(83));
  Check('noot 94 is HIT', 'HIT', Mc303DrumGroupName(94));
  Check('noot 95 is OTHERS', 'OTHERS', Mc303DrumGroupName(95));
  Check('noot 118 is OTHERS', 'OTHERS', Mc303DrumGroupName(118));
  Check('buiten het bereik geen groep', '', Mc303DrumGroupName(5));

  // het programmanummer van een ritmeset
  Check('PC 1 is de eerste set', '0', IntToStr(Mc303RhythmSetIndex(1)));
  Check('PC 26 is de Brush Set', '4', IntToStr(Mc303RhythmSetIndex(26)));
  Check('PC 81 is de laatste set', '11', IntToStr(Mc303RhythmSetIndex(81)));
  Check('PC 2 is geen ritmeset', '-1', IntToStr(Mc303RhythmSetIndex(2)));

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
