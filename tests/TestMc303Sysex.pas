program TestMc303Sysex;

{$MODE Delphi}
{$APPTYPE CONSOLE}

{ Controleert uMc303Sysex met de berichten uit de Roland-documentatie: "MC-303 System Exclusive
  Messages" (SN60, Rx. Note Message van alle 16 parts) en "Advanced MIDI Programming with the
  MC-303" (voorbeelden). Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -Fu..\..\shared TestMc303Sysex.pas }

uses
  SysUtils, uRolandSysEx, uMc303Sysex;

const
  // derde adresbyte en checksum per part 1..16, uit Mc303sys.pdf (Rx. Note Message uit en aan)
  cThird: array[1..16] of Byte =
    ($18, $1A, $1B, $1C, $1D, $1E, $1F, $10, $11, $19, $12, $13, $14, $15, $16, $17);
  cSumOff: array[1..16] of Byte =
    ($20, $1E, $1D, $1C, $1B, $1A, $19, $28, $27, $1F, $26, $25, $24, $23, $22, $21);
  cSumOn: array[1..16] of Byte =
    ($1F, $1D, $1C, $1B, $1A, $19, $18, $27, $26, $1E, $25, $24, $23, $22, $21, $20);

var
  gFails: Integer = 0;
  gChecks: Integer = 0;

function Hex(const ABytes: TBytes): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(ABytes) do
  begin
    if i > 0 then Result := Result + ' ';
    Result := Result + IntToHex(ABytes[i], 2);
  end;
end;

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

procedure CheckSetRaises(const AName: string; AId: TMc303ParamId; APart, AValue: Integer);
var
  lRaised: Boolean;
begin
  lRaised := False;
  try
    Mc303SetParam($10, AId, APart, AValue);
  except
    on ERolandSysEx do lRaised := True;
  end;
  if lRaised then Check(AName, 'fout', 'fout') else Check(AName, 'fout', 'geen fout');
end;

{ Elk adres van elke parameter (en elk part) komt via Mc303FindParam bij dezelfde parameter terug,
  en geen twee parameters delen een adres. }
procedure TestFindParam;
var
  lId, lFoundId: TMc303ParamId;
  lPart, lFoundPart, lFirst, lLast: Integer;
  lOk, lAll: Boolean;
begin
  lAll := True;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
  begin
    if Mc303Params[lId].Scope = msSystem then
    begin
      lFirst := 0;
      lLast := 0;
    end
    else
    begin
      lFirst := 1;
      lLast := MC303_PARTS;
    end;
    for lPart := lFirst to lLast do
    begin
      lOk := Mc303FindParam(Mc303Addr(lId, lPart), lFoundId, lFoundPart) and
             (lFoundId = lId) and (lFoundPart = lPart);
      if not lOk then
      begin
        lAll := False;
        WriteLn('  niet teruggevonden: ', Mc303Params[lId].Name, ' part ', lPart);
      end;
    end;
  end;
  Check('alle adressen zijn terug te vinden', 'True', BoolToStr(lAll, True));
  Check('onbekend adres', 'False',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $40, $01, $3F + 1]), lFoundId, lFoundPart), True));
  Check('adres van een andere parameter in hetzelfde blok', 'False',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $40, $01, $00]), lFoundId, lFoundPart), True));
end;

{ Een reeks naast elkaar liggende parameters in een keer opvragen: de grootte klopt, het begin- en
  eindadres liggen in dezelfde reeks, en elke byte van het antwoord vindt zijn parameter. }
procedure TestRange;
var
  lPart, lSize, i: Integer;
  lId: TMc303ParamId;
  lFoundPart: Integer;
  lRaised: Boolean;
begin
  Check('reeks level t/m reverb send', '10', IntToStr(Mc303RangeSize(mpPartLevel, mpReverbSend)));
  Check('reeks tone modify 1 t/m 8', '8', IntToStr(Mc303RangeSize(mpToneVibratoRate, mpToneVibratoDelay)));
  Check('reeks van een parameter', '1', IntToStr(Mc303RangeSize(mpPartPan, mpPartPan)));
  for lPart := 1 to MC303_PARTS do
  begin
    lSize := Mc303RangeSize(mpPartLevel, mpReverbSend);
    Check(Format('part %d: eind van de reeks', [lPart]), IntToHex(Mc303Addr(mpReverbSend, lPart), 8),
      IntToHex(Mc303Addr(mpPartLevel, lPart) + lSize - 1, 8));
  end;
  // de panpot (offset 1C) ligt in de reeks level (19) .. reverb send (22), op zijn plaats
  i := Mc303Params[mpPartPan].Offset - Mc303Params[mpPartLevel].Offset;
  Check('panpot in de reeks', 'True',
    BoolToStr(Mc303FindParam(Mc303Addr(mpPartLevel, 5) + i, lId, lFoundPart) and
      (lId = mpPartPan) and (lFoundPart = 5), True));

  lRaised := False;
  try
    Mc303RangeSize(mpReverbSend, mpPartLevel);                  // omgekeerd
  except
    on ERolandSysEx do lRaised := True;
  end;
  Check('omgekeerde reeks', 'True', BoolToStr(lRaised, True));
  lRaised := False;
  try
    Mc303RangeSize(mpReverbMacro, mpPartLevel);                 // systeem en part door elkaar
  except
    on ERolandSysEx do lRaised := True;
  end;
  Check('systeem en part door elkaar', 'True', BoolToStr(lRaised, True));
end;

var
  p: Integer;
  lExp: string;
begin
  { Rx. Note Message van alle 16 parts, uit en aan (Mc303sys.pdf) }
  for p := 1 to 16 do
  begin
    lExp := Format('F0 41 10 00 03 12 00 40 %s 08 00 %s F7',
      [IntToHex(cThird[p], 2), IntToHex(cSumOff[p], 2)]);
    Check(Format('part %d note uit', [p]), lExp,
      Hex(Mc303SetParam($10, mpRxNoteMessage, p, 0)));
    lExp := Format('F0 41 10 00 03 12 00 40 %s 08 01 %s F7',
      [IntToHex(cThird[p], 2), IntToHex(cSumOn[p], 2)]);
    Check(Format('part %d note aan', [p]), lExp,
      Hex(Mc303SetParam($10, mpRxNoteMessage, p, 1)));
  end;

  { Voorbeelden uit "Advanced MIDI Programming with the MC-303" }
  Check('reverb macro delay', 'F0 41 10 00 03 12 00 40 01 30 06 09 F7',
    Hex(Mc303SetParam($10, mpReverbMacro, 0, 6)));
  Check('chorus macro flanger', 'F0 41 10 00 03 12 00 40 01 38 05 02 F7',
    Hex(Mc303SetParam($10, mpChorusMacro, 0, 5)));
  Check('part 12 panpot random', 'F0 41 10 00 03 12 00 40 13 1C 00 11 F7',
    Hex(Mc303SetParam($10, mpPartPan, 12, 0)));
  Check('part 8 LFO square', 'F0 41 10 00 03 12 00 40 10 39 03 74 F7',
    Hex(Mc303SetParam($10, mpLfoWaveform, 8, 3)));

  { RQ1 en adressen }
  Check('RQ1 reverb macro', 'F0 41 10 00 03 11 00 40 01 30 00 00 00 01 0E F7',
    Hex(Mc303RequestParam($10, mpReverbMacro)));
  Check('adres reverb macro', '001000B0', IntToHex(Mc303Addr(mpReverbMacro), 8));

  { Waarden buiten het bereik, ongeldig part }
  CheckSetRaises('reverb macro 8', mpReverbMacro, 0, 8);
  CheckSetRaises('tone modify 13', mpToneCutoff, 1, $0D);
  CheckSetRaises('part 0', mpPartLevel, 0, 1);
  CheckSetRaises('part 17', mpPartLevel, 17, 1);

  { Elke parameter heeft een standaardwaarde binnen zijn bereik }
  for p := Ord(Low(TMc303ParamId)) to Ord(High(TMc303ParamId)) do
    with Mc303Params[TMc303ParamId(p)] do
      if (Default < Min) or (Default > Max) then
      begin
        Inc(gFails);
        WriteLn('FOUT  standaardwaarde buiten bereik: ', Name);
      end;

  TestFindParam;
  TestRange;

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
