unit uMc303Settings;

{$mode objfpc}{$H+}

{ Het bestand met instellingen van de editor (opslaan en laden): een tekstbestand met een regel per
  waarde, gemaakt van de namen van de parameters, dus ook zonder de editor te lezen en te wijzigen.

    MC-303 editor settings 1
    system|Master Volume=100
    part 3|Part Level=90
    drum 1 36|Drum Level=110          (kaart 1 of 2 en de noot 0..127)

  Een regel begint met het bereik (system, part N of drum M N), dan een streepje | en de naam van de
  parameter zoals in Mc303Params, dan = en de waarde (een geheel getal). Regels die met # beginnen en
  lege regels worden overgeslagen. Dit is alleen tekst en getallen (geen scherm en geen MIDI), zodat het
  met gewone FPC te testen is. Het scherm (TMc303Frame) bewaart alleen de waarden die het kent: wat uit
  de MC-303 gelezen is of wat de gebruiker veranderd heeft. }

interface

uses
  SysUtils, uMc303Sysex;

const
  MC303_SETTINGS_HEADER = 'MC-303 editor settings 1';

{ De regel voor parameter AId van deel APart met waarde AValue ('part 3|Part Level=90'). }
function Mc303SettingsLine(AId: TMc303ParamId; APart, AValue: Integer): string;
{ Leest een regel. False als het geen geldige regel is: een onbekende naam, een deel dat niet bij de
  parameter hoort, geen getal of een waarde buiten het bereik van de parameter. }
function Mc303ParseSettingsLine(const ALine: string; out AId: TMc303ParamId; out APart,
  AValue: Integer): Boolean;
{ True voor een lege regel of een opmerking (begint met #): die telt niet als overgeslagen. }
function Mc303IsSettingsComment(const ALine: string): Boolean;
{ True als de eerste regel van een bestand de kop van dit bestandstype is. }
function Mc303SettingsHeaderOk(const AFirstLine: string): Boolean;

implementation

function ScopeText(AId: TMc303ParamId; APart: Integer): string;
begin
  case Mc303Params[AId].Scope of
    msSystem: Result := 'system';
    msPart: Result := 'part ' + IntToStr(APart);
  else
    Result := Format('drum %d %d', [APart div MC303_DRUM_NOTES + 1, APart mod MC303_DRUM_NOTES]);
  end;
end;

function Mc303SettingsLine(AId: TMc303ParamId; APart, AValue: Integer): string;
begin
  Result := ScopeText(AId, APart) + '|' + Mc303Params[AId].Name + '=' + IntToStr(AValue);
end;

{ Zet de tekst van het bereik om in het scope en het deel. }
function ParseScope(const AText: string; out AScope: TMc303Scope; out APart: Integer): Boolean;
var
  lText: string;
  lSpace, lMap, lNote: Integer;
begin
  Result := False;
  APart := 0;
  lText := LowerCase(Trim(AText));
  if lText = 'system' then
  begin
    AScope := msSystem;
    Exit(True);
  end;
  lSpace := Pos(' ', lText);
  if lSpace = 0 then Exit;
  if Copy(lText, 1, lSpace - 1) = 'part' then
  begin
    AScope := msPart;
    if not TryStrToInt(Trim(Copy(lText, lSpace + 1, MaxInt)), APart) then Exit;
    Result := (APart >= 1) and (APart <= MC303_PARTS);
  end
  else if Copy(lText, 1, lSpace - 1) = 'drum' then
  begin
    AScope := msDrum;
    lText := Trim(Copy(lText, lSpace + 1, MaxInt));
    lSpace := Pos(' ', lText);
    if lSpace = 0 then Exit;
    if not TryStrToInt(Copy(lText, 1, lSpace - 1), lMap) then Exit;
    if not TryStrToInt(Trim(Copy(lText, lSpace + 1, MaxInt)), lNote) then Exit;
    if (lMap < 1) or (lMap > MC303_DRUM_MAPS) or (lNote < 0) or (lNote >= MC303_DRUM_NOTES) then Exit;
    APart := Mc303DrumSlot(lMap - 1, lNote);
    Result := True;
  end;
end;

function Mc303IsSettingsComment(const ALine: string): Boolean;
var
  lLine: string;
begin
  lLine := Trim(ALine);
  Result := (lLine = '') or (lLine[1] = '#');
end;

function Mc303ParseSettingsLine(const ALine: string; out AId: TMc303ParamId; out APart,
  AValue: Integer): Boolean;
var
  lLine, lName: string;
  lBar, lEq: Integer;
  lScope: TMc303Scope;
  lId: TMc303ParamId;
begin
  Result := False;
  AId := Low(TMc303ParamId);
  APart := 0;
  AValue := 0;
  if Mc303IsSettingsComment(ALine) then Exit;
  lLine := Trim(ALine);
  lBar := Pos('|', lLine);
  if lBar = 0 then Exit;
  lEq := Pos('=', lLine);
  if lEq < lBar then Exit;
  if not ParseScope(Copy(lLine, 1, lBar - 1), lScope, APart) then Exit;
  lName := Trim(Copy(lLine, lBar + 1, lEq - lBar - 1));
  if not TryStrToInt(Trim(Copy(lLine, lEq + 1, MaxInt)), AValue) then Exit;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    if (Mc303Params[lId].Scope = lScope) and SameText(Mc303Params[lId].Name, lName) then
    begin
      if (AValue < Mc303Params[lId].Min) or (AValue > Mc303Params[lId].Max) then Exit;
      AId := lId;
      Exit(True);
    end;
end;

function Mc303SettingsHeaderOk(const AFirstLine: string): Boolean;
begin
  Result := Trim(AFirstLine) = MC303_SETTINGS_HEADER;
end;

end.
