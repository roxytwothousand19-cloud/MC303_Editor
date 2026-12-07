program TestSettings;

{$mode objfpc}{$H+}
{$APPTYPE CONSOLE}

{ Controleert het instellingenbestand (uMc303Settings): de regels, het teruglezen van elke parameter
  en wat er met ongeldige regels gebeurt. Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -Fu..\..\RolandShared -FE..\.build -FU..\.build TestSettings.pas }

uses
  SysUtils, uMc303Sysex, uMc303Settings;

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

var
  lId, lId2, lJ: TMc303ParamId;
  lPart, lPart2, lValue, lValue2, lBad, lDup, lK: Integer;
  lLine: string;
begin
  // de vorm van de regels
  Check('systeem', 'system|Master Volume=100', Mc303SettingsLine(mpMasterVolume, 0, 100));
  Check('part', 'part 3|Part Level=90', Mc303SettingsLine(mpPartLevel, 3, 90));
  Check('drum: kaart 1 noot 36', 'drum 1 36|Drum Level=110', Mc303SettingsLine(mpDrumLevel, Mc303DrumSlot(0, 36), 110));
  Check('drum: kaart 2 noot 119', 'drum 2 119|Drum Panpot=0', Mc303SettingsLine(mpDrumPanpot, Mc303DrumSlot(1, 119), 0));

  // elke parameter komt terug (op een geldig deel, met zijn laagste en hoogste waarde)
  lBad := 0;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
  begin
    case Mc303Params[lId].Scope of
      msSystem: lPart := 0;
      msPart: lPart := 16;
    else
      lPart := Mc303DrumSlot(1, 127);
    end;
    for lK := 0 to 1 do
    begin
      if lK = 0 then lValue2 := Mc303Params[lId].Min else lValue2 := Mc303Params[lId].Max;
      lLine := Mc303SettingsLine(lId, lPart, lValue2);
      if not Mc303ParseSettingsLine(lLine, lId2, lPart2, lValue) or (lId2 <> lId) or (lPart2 <> lPart) or
         (lValue <> lValue2) then
      begin
        Inc(lBad);
        WriteLn('  niet terug te lezen: ', lLine);
      end;
    end;
  end;
  Check('elke parameter is terug te lezen (min en max)', '0', IntToStr(lBad));

  // de namen zijn uniek binnen een soort (anders is een regel dubbelzinnig)
  lDup := 0;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    for lJ := Succ(lId) to High(TMc303ParamId) do
      if (Mc303Params[lId].Scope = Mc303Params[lJ].Scope) and SameText(Mc303Params[lId].Name, Mc303Params[lJ].Name) then
      begin
        Inc(lDup);
        WriteLn('  dubbele naam: ', Mc303Params[lId].Name);
      end;
  Check('geen dubbele parameternamen binnen een soort', '0', IntToStr(lDup));
  lDup := 0;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    if Pos('|', Mc303Params[lId].Name) + Pos('=', Mc303Params[lId].Name) > 0 then Inc(lDup);
  Check('geen | of = in een naam', '0', IntToStr(lDup));

  // het teruglezen van los geschreven regels
  Check('hoofdletters en spaties maken niet uit', 'True',
    B(Mc303ParseSettingsLine('  PART 3 | part level = 90  ', lId, lPart, lValue) and (lId = mpPartLevel) and (lPart = 3) and (lValue = 90)));
  Mc303ParseSettingsLine('drum 2 36|Drum Level=1', lId, lPart, lValue);
  Check('kaart 2 noot 36 is plek 164', '164', IntToStr(lPart));

  // ongeldige regels
  Check('een onbekende naam', 'False', B(Mc303ParseSettingsLine('part 1|Bestaat Niet=3', lId, lPart, lValue)));
  Check('een systeemnaam bij een part', 'False', B(Mc303ParseSettingsLine('part 1|Master Volume=3', lId, lPart, lValue)));
  Check('part 0', 'False', B(Mc303ParseSettingsLine('part 0|Part Level=3', lId, lPart, lValue)));
  Check('part 17', 'False', B(Mc303ParseSettingsLine('part 17|Part Level=3', lId, lPart, lValue)));
  Check('kaart 3', 'False', B(Mc303ParseSettingsLine('drum 3 36|Drum Level=3', lId, lPart, lValue)));
  Check('noot 128', 'False', B(Mc303ParseSettingsLine('drum 1 128|Drum Level=3', lId, lPart, lValue)));
  Check('geen getal', 'False', B(Mc303ParseSettingsLine('part 1|Part Level=abc', lId, lPart, lValue)));
  Check('een waarde te hoog', 'False', B(Mc303ParseSettingsLine('part 1|Part Level=128', lId, lPart, lValue)));
  Check('een waarde te laag', 'False', B(Mc303ParseSettingsLine('part 1|Part Level=-1', lId, lPart, lValue)));
  Check('geen streepje', 'False', B(Mc303ParseSettingsLine('part 1 Part Level=3', lId, lPart, lValue)));
  Check('geen is-teken', 'False', B(Mc303ParseSettingsLine('part 1|Part Level', lId, lPart, lValue)));
  Check('een lege regel', 'False', B(Mc303ParseSettingsLine('', lId, lPart, lValue)));
  Check('een opmerking', 'False', B(Mc303ParseSettingsLine('# part 1|Part Level=3', lId, lPart, lValue)));
  Check('een lege regel is een opmerking', 'True', B(Mc303IsSettingsComment('   ')));
  Check('een # is een opmerking', 'True', B(Mc303IsSettingsComment(' # hallo')));
  Check('een gewone regel is geen opmerking', 'False', B(Mc303IsSettingsComment('part 1|Part Level=3')));

  // de kop
  Check('de kop klopt', 'True', B(Mc303SettingsHeaderOk(MC303_SETTINGS_HEADER)));
  Check('de kop met spaties', 'True', B(Mc303SettingsHeaderOk('  ' + MC303_SETTINGS_HEADER + ' ')));
  Check('een andere kop', 'False', B(Mc303SettingsHeaderOk('MC-303 editor settings 2')));
  Check('een lege kop', 'False', B(Mc303SettingsHeaderOk('')));

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
