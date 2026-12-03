program TestPatterns;

{$mode objfpc}{$H+}
{$APPTYPE CONSOLE}

{ Controleert de naslaglijsten (uMc303Patterns): de aantallen, de nummering, de bereiken en een aantal
  regels die in de handleiding goed te lezen waren. Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -FE..\.build -FU..\.build TestPatterns.pas }

uses
  SysUtils, uMc303Patterns;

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

function B(AValue: Boolean): string;
begin
  Result := BoolToStr(AValue, True);
end;

{ Zijn de nummers van een reeks letter-01, letter-02, ... op volgorde? Geeft het aantal fouten. }
function CountPatternOrder: Integer;
var
  i, lNum: Integer;
  lLetter: Char;
  lExpect: Integer;
begin
  Result := 0;
  lLetter := #0;
  lExpect := 0;
  for i := 0 to MC303_PRESET_PATTERNS - 1 do
  begin
    if Mc303PresetPatterns[i].No[1] <> lLetter then
    begin
      lLetter := Mc303PresetPatterns[i].No[1];
      lExpect := 1;
    end;
    lNum := StrToIntDef(Copy(Mc303PresetPatterns[i].No, 3, 2), -1);
    if (lNum <> lExpect) or (Mc303PresetPatterns[i].No[2] <> '-') then Inc(Result);
    Inc(lExpect);
  end;
end;

function CountPhraseOrder: Integer;
var
  i, lNum: Integer;
  lLetter: Char;
  lExpect: Integer;
begin
  Result := 0;
  lLetter := #0;
  lExpect := 0;
  for i := 0 to MC303_PRESET_PHRASES - 1 do
  begin
    if Mc303PresetPhrases[i].No[1] <> lLetter then
    begin
      lLetter := Mc303PresetPhrases[i].No[1];
      lExpect := 1;
    end;
    lNum := StrToIntDef(Copy(Mc303PresetPhrases[i].No, 3, 2), -1);
    if lNum <> lExpect then Inc(Result);
    Inc(lExpect);
  end;
end;

var
  i, lBad, lA, lB, lC: Integer;
  lTempo: Double;
begin
  DefaultFormatSettings.DecimalSeparator := '.';

  // de aantallen
  Check('133 patronen', '133', IntToStr(MC303_PRESET_PATTERNS));
  Check('211 phrases', '211', IntToStr(MC303_PRESET_PHRASES));
  Check('34 arpeggio-stijlen', '34', IntToStr(MC303_ARPEGGIO_STYLES));
  lA := 0; lB := 0; lC := 0;
  for i := 0 to MC303_PRESET_PATTERNS - 1 do
    case Mc303PresetPatterns[i].No[1] of
      'A': Inc(lA);
      'B': Inc(lB);
      'C': Inc(lC);
    end;
  Check('50 patronen in A', '50', IntToStr(lA));
  Check('50 patronen in B', '50', IntToStr(lB));
  Check('33 patronen in C', '33', IntToStr(lC));

  // de nummering en de bereiken
  Check('de patroonnummers lopen op in elke reeks', '0', IntToStr(CountPatternOrder));
  Check('de phrasenummers lopen op in elke reeks', '0', IntToStr(CountPhraseOrder));
  lBad := 0;
  for i := 0 to MC303_PRESET_PATTERNS - 1 do
    with Mc303PresetPatterns[i] do
    begin
      lTempo := StrToFloatDef(Tempo, -1);
      if (lTempo < 60) or (lTempo > 200) then Inc(lBad);
      if not (Measures in [2, 4, 8, 16]) then Inc(lBad);
      if (Name = '') or (Author = '') then Inc(lBad);
    end;
  Check('tempo 60-200, maten 2/4/8/16, naam en auteur ingevuld', '0', IntToStr(lBad));
  lBad := 0;
  for i := 0 to MC303_PRESET_PHRASES - 1 do
    with Mc303PresetPhrases[i] do
    begin
      if not (Measures in [1, 2, 4, 8]) then Inc(lBad);
      if (Category = '') or (PhraseType = '') then Inc(lBad);
    end;
  Check('phrases: maten 1/2/4/8, categorie en soort ingevuld', '0', IntToStr(lBad));

  // regels die goed te lezen waren
  Check('A-01 naam', 'Goa Trance Pattern 1', Mc303PresetPatterns[0].Name);
  Check('A-01 tempo', '147.0', Mc303PresetPatterns[0].Tempo);
  Check('A-01 maten', '8', IntToStr(Mc303PresetPatterns[0].Measures));
  Check('A-01 auteur', 'MASA', Mc303PresetPatterns[0].Author);
  Check('B-31 naam', 'Hip Hop Pattern 1', Mc303PresetPatterns[80].Name);
  Check('B-31 tempo', '80.0', Mc303PresetPatterns[80].Tempo);
  Check('C-30 maten (2)', '2', IntToStr(Mc303PresetPatterns[129].Measures));
  Check('C-33 naam', 'Samba Pattern', Mc303PresetPatterns[132].Name);
  Check('C-33 auteur', 'GigBag/Terra', Mc303PresetPatterns[132].Author);
  Check('E-01', 'Goa Trance Drums Pattern', Mc303PresetPhrases[0].Category + ' ' + Mc303PresetPhrases[0].PhraseType);
  Check('F-08 is een snare roll van 8 maten', 'Snare Roll 8', Mc303PresetPhrases[57].PhraseType + ' ' + IntToStr(Mc303PresetPhrases[57].Measures));
  Check('H-15 is disc noise van 8 maten', 'Disc Noise 8', Mc303PresetPhrases[164].PhraseType + ' ' + IntToStr(Mc303PresetPhrases[164].Measures));
  Check('de laatste phrase is i-11', 'i-11', Mc303PresetPhrases[210].No);

  // de arpeggio-stijlen
  Check('de eerste stijl', '1/4', Mc303ArpeggioStyles[0].Style);
  Check('de laatste stijl', 'LIMITLESS', Mc303ArpeggioStyles[33].Style);
  lBad := 0;
  for i := 0 to MC303_ARPEGGIO_STYLES - 1 do
    with Mc303ArpeggioStyles[i] do
    begin
      if (Style = '') or (Motif = '') or (Beat = '') then Inc(lBad);
      if (Accent <> '0-100%') or (Shuffle <> '50-90%') then Inc(lBad);
      if Pos('*', Mc303ArpeggioMotifText(Motif)) > 0 then Inc(lBad);   // een sterretje is uitgeschreven
    end;
  Check('elke stijl is compleet en elk sterretje is uitgeschreven', '0', IntToStr(lBad));
  Check('motief all', 'all values can be specified', Mc303ArpeggioMotifText('all'));
  Check('motief all (*1)', 'all, except CHORD and BASS+CHORD 1-5', Mc303ArpeggioMotifText('all (*1)'));
  Check('motief *3', 'BASS+CHORD 4, BASS+CHORD 5', Mc303ArpeggioMotifText('*3'));
  Check('een gewoon motief blijft', 'CHORD', Mc303ArpeggioMotifText('CHORD'));
  Check('PORTAMENTO', 'PORTA 1-11', Mc303ArpeggioStyles[6].Beat);
  Check('RHYTHM GTR 4', 'MUTE 9, 10, 11, 16', Mc303ArpeggioStyles[19].Beat);

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
