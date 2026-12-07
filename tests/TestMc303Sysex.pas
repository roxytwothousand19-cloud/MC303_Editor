program TestMc303Sysex;

{$MODE Delphi}
{$APPTYPE CONSOLE}

{ Controleert uMc303Sysex met de berichten uit de Roland-documentatie: "MC-303 System Exclusive
  Messages" (SN60, Rx. Note Message van alle 16 parts) en "Advanced MIDI Programming with the
  MC-303" (voorbeelden). Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -Fu..\..\RolandShared TestMc303Sysex.pas }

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

{ De controller-instellingen (mod, bend, CAf, PAf, CC1, CC2 met elk 11 waarden) volgens het patroon
  in de MIDI Implementation. }
procedure TestControllers;
var
  lSource: TMc303Source;
  lCtl: TMc303Ctl;
  lId: TMc303ParamId;
  lOk: Boolean;
begin
  Check('MOD pitch deel 1', IntToHex(RolandAddr([$00, $40, $28, $00]), 8),
    IntToHex(Mc303Addr(mpModPitch, 1), 8));
  Check('BEND cutoff deel 3', IntToHex(RolandAddr([$00, $40, $2B, $11]), 8),
    IntToHex(Mc303Addr(mpBendCutoff, 3), 8));
  Check('CAf LFO1 rate deel 2', IntToHex(RolandAddr([$00, $40, $2A, $23]), 8),
    IntToHex(Mc303Addr(mpCafLfo1Rate, 2), 8));
  Check('PAf LFO2 TVA deel 10', IntToHex(RolandAddr([$00, $40, $29, $3A]), 8),
    IntToHex(Mc303Addr(mpPafLfo2Tva, 10), 8));
  Check('CC1 pitch deel 16', IntToHex(RolandAddr([$00, $40, $27, $40]), 8),
    IntToHex(Mc303Addr(mpCc1Pitch, 16), 8));
  Check('CC2 LFO2 TVA deel 8', IntToHex(RolandAddr([$00, $40, $20, $5A]), 8),
    IntToHex(Mc303Addr(mpCc2Lfo2Tva, 8), 8));

  Check('Mc303CtlParam', 'True', BoolToStr(
    (Mc303CtlParam(srcMod, ctlPitch) = mpModPitch) and
    (Mc303CtlParam(srcCaf, ctlLfo1Tva) = mpCafLfo1Tva) and
    (Mc303CtlParam(srcCc2, ctlLfo2Tva) = mpCc2Lfo2Tva), True));
  Check('naam', 'BEND Pitch Control', Mc303Params[mpBendPitch].Name);
  Check('reeks van een bron', '11', IntToStr(Mc303RangeSize(mpBendPitch, mpBendLfo2Tva)));

  { bend heeft een eigen pitchbereik: 0..+24 semitonen, standaard +2 }
  Check('BEND pitch bereik', '64..88 42', Format('%d..%d %s', [Mc303Params[mpBendPitch].Min,
    Mc303Params[mpBendPitch].Max, IntToHex(Mc303Params[mpBendPitch].Default, 2)]));
  Check('MOD pitch bereik', '40..88 40', Format('%d..%d %s', [Mc303Params[mpModPitch].Min,
    Mc303Params[mpModPitch].Max, IntToHex(Mc303Params[mpModPitch].Default, 2)]));
  Check('MOD LFO1 pitch depth standaard', '0A', IntToHex(Mc303Params[mpModLfo1Pitch].Default, 2));
  Check('CC1 LFO1 pitch depth standaard', '00', IntToHex(Mc303Params[mpCc1Lfo1Pitch].Default, 2));
  Check('LFO2 rate standaard', '40', IntToHex(Mc303Params[mpPafLfo2Rate].Default, 2));

  { elke bron: offsets 0..A, 10..1A, ... in volgorde, alle in groep 2 }
  lOk := True;
  for lSource := Low(TMc303Source) to High(TMc303Source) do
    for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
    begin
      lId := Mc303CtlParam(lSource, lCtl);
      if (Mc303Params[lId].Offset <> Ord(lSource) * 16 + Ord(lCtl)) or
         (Mc303Params[lId].Third <> 2) or (Mc303Params[lId].Scope <> msPart) then
        lOk := False;
    end;
  Check('offsets volgen het patroon', 'True', BoolToStr(lOk, True));

  { een controller-instelling gaat als DT1 de deur uit, binnen zijn bereik }
  Check('bend pitch +3 semitonen op deel 1', 'F0 41 10 00 03 12 00 40 28 10 43 45 F7',
    Hex(Mc303SetParam($10, mpBendPitch, 1, $43)));
  CheckSetRaises('bend pitch onder 0', mpBendPitch, 1, $3F);
end;

function B(const AValues: array of Byte): TBytes;
var
  i: Integer;
begin
  Result := nil;
  SetLength(Result, Length(AValues));
  for i := 0 to High(AValues) do
    Result[i] := AValues[i];
end;

{ De part-instellingen van mixer setup 2: ontvangstschakelaars, mono/poly, assign mode, pitch,
  velocity sense, key range en controllernummers, en de fijne pitch-offset die als twee nibbles
  (halve bytes) wordt verstuurd. }
procedure TestMixer2;
var
  lValue, lPart: Integer;
  lData: TBytes;
  lId: TMc303ParamId;
  lOk: Boolean;
begin
  Check('Rx. pitch bend deel 1', IntToHex(RolandAddr([$00, $40, $18, $03]), 8),
    IntToHex(Mc303Addr(mpRxPitchBend, 1), 8));
  Check('Rx. bank select deel 16', IntToHex(RolandAddr([$00, $40, $17, $23]), 8),
    IntToHex(Mc303Addr(mpRxBankSelect, 16), 8));
  Check('reeks Rx. schakelaars t/m bank select', '33',
    IntToStr(Mc303RangeSize(mpRxPitchBend, mpRxBankSelect)));

  { de fijne pitch-offset: twee nibbles, waarde = hoog * 16 + laag; standaard 80H = 08 00 }
  Check('fijne offset is twee bytes', '2', IntToStr(Mc303ParamSize(mpPitchOffsetFine)));
  Check('andere parameter is een byte', '1', IntToStr(Mc303ParamSize(mpPartLevel)));
  Check('fijne offset 80H', 'F0 41 10 00 03 12 00 40 18 17 08 00 09 F7',
    Hex(Mc303SetParam($10, mpPitchOffsetFine, 1, $80)));
  Check('fijne offset 08H (-12 Hz)', '00 08', Hex(Mc303ParamBytes(mpPitchOffsetFine, $08)));
  Check('fijne offset F8H (+12 Hz)', '0F 08', Hex(Mc303ParamBytes(mpPitchOffsetFine, $F8)));
  Check('opvragen fijne offset', 'F0 41 10 00 03 11 00 40 18 17 00 00 00 02 0F F7',
    Hex(Mc303RequestParam($10, mpPitchOffsetFine, 1)));

  Check('lezen 08 00', '128', IntToStr(Ord(Mc303ReadValue(mpPitchOffsetFine, B([$08, $00]), 0, lValue)) * lValue));
  Check('lezen 0F 08', '248', IntToStr(Ord(Mc303ReadValue(mpPitchOffsetFine, B([$0F, $08]), 0, lValue)) * lValue));
  Check('lezen op een plek in een reeks', '99',
    IntToStr(Ord(Mc303ReadValue(mpPartLevel, B([1, 2, 99]), 2, lValue)) * lValue));
  Check('te weinig bytes voor twee nibbles', 'False',
    BoolToStr(Mc303ReadValue(mpPitchOffsetFine, B([$08]), 0, lValue), True));
  Check('geen byte', 'False', BoolToStr(Mc303ReadValue(mpPartLevel, nil, 0, lValue), True));
  Check('rondje fijne offset', 'True', BoolToStr(
    Mc303ReadValue(mpPitchOffsetFine, Mc303ParamBytes(mpPitchOffsetFine, $B3), 0, lValue) and
    (lValue = $B3), True));

  { het Tone Number: twee bytes [CC#00, PC - 1] }
  Check('Tone Number is twee bytes', '2', IntToStr(Mc303ParamSize(mpToneNumber)));
  Check('Tone Number deel 1', IntToHex(RolandAddr([$00, $40, $18, $00]), 8),
    IntToHex(Mc303Addr(mpToneNumber, 1), 8));
  Check('101 Bass 1 (CC00 64, PC 10)', '40 09', Hex(Mc303ParamBytes(mpToneNumber, 64 * 128 + 9)));
  Check('Sky Vox (CC00 71, PC 35)', '47 22', Hex(Mc303ParamBytes(mpToneNumber, 71 * 128 + 34)));
  Check('Tone Number DT1 deel 1', 'F0 41 10 00 03 12 00 40 18 00 40 09 5F F7',
    Hex(Mc303SetParam($10, mpToneNumber, 1, 64 * 128 + 9)));
  Check('Tone Number RQ1', 'F0 41 10 00 03 11 00 40 18 00 00 00 00 02 26 F7',
    Hex(Mc303RequestParam($10, mpToneNumber, 1)));

  { Master Tune: vier nibbles op 00 40 00 00, 400H is 0 cent (MIDI Implementation blz. 107) }
  Check('Master Tune is vier bytes', '4', IntToStr(Mc303ParamSize(mpMasterTune)));
  Check('Master Tune adres', IntToHex(RolandAddr([$00, $40, $00, $00]), 8), IntToHex(Mc303Addr(mpMasterTune), 8));
  Check('0 cent is 00 04 00 00', '00 04 00 00', Hex(Mc303ParamBytes(mpMasterTune, $400)));
  Check('+100 cent (7E8H) is 00 07 0E 08', '00 07 0E 08', Hex(Mc303ParamBytes(mpMasterTune, $7E8)));
  Check('-100 cent (018H) is 00 00 01 08', '00 00 01 08', Hex(Mc303ParamBytes(mpMasterTune, $018)));
  Check('Master Tune DT1 (0 cent)', 'F0 41 10 00 03 12 00 40 00 00 00 04 00 00 3C F7',
    Hex(Mc303SetParam($10, mpMasterTune, 0, $400)));
  Check('Master Tune DT1 (+100 cent)', 'F0 41 10 00 03 12 00 40 00 00 00 07 0E 08 23 F7',
    Hex(Mc303SetParam($10, mpMasterTune, 0, $7E8)));
  Check('Master Tune RQ1', 'F0 41 10 00 03 11 00 40 00 00 00 00 00 04 3C F7',
    Hex(Mc303RequestParam($10, mpMasterTune)));
  Check('Master Tune lezen (0 cent)', '1024',
    BoolToStr(Mc303ReadValue(mpMasterTune, B([0, 4, 0, 0]), 0, lValue), '1024', '?'));
  Check('...de waarde', '1024', IntToStr(lValue));
  Mc303ReadValue(mpMasterTune, B([0, 7, 14, 8]), 0, lValue);
  Check('Master Tune lezen (+100 cent)', '2024', IntToStr(lValue));
  CheckSetRaises('Master Tune onder -100 cent', mpMasterTune, 0, $017);
  CheckSetRaises('Master Tune boven +100 cent', mpMasterTune, 0, $7E9);

  { Voice Reserve: 16 bytes op 00 40 01 10, in de volgorde deel 10, 1..9, 11..16 }
  Check('Voice Reserve deel 10 is de eerste byte', IntToHex(RolandAddr([$00, $40, $01, $10]), 8),
    IntToHex(Mc303Addr(Mc303VoiceReserveId(10)), 8));
  Check('Voice Reserve deel 1', IntToHex(RolandAddr([$00, $40, $01, $11]), 8),
    IntToHex(Mc303Addr(Mc303VoiceReserveId(1)), 8));
  Check('Voice Reserve deel 9', IntToHex(RolandAddr([$00, $40, $01, $19]), 8),
    IntToHex(Mc303Addr(Mc303VoiceReserveId(9)), 8));
  Check('Voice Reserve deel 11 komt na deel 9', IntToHex(RolandAddr([$00, $40, $01, $1A]), 8),
    IntToHex(Mc303Addr(Mc303VoiceReserveId(11)), 8));
  Check('Voice Reserve deel 16 is de laatste byte', IntToHex(RolandAddr([$00, $40, $01, $1F]), 8),
    IntToHex(Mc303Addr(Mc303VoiceReserveId(16)), 8));
  Check('16 bytes in een opvraging', '16', IntToStr(Mc303RangeSize(mpVoiceReserve10, mpVoiceReserve16)));
  Check('Voice Reserve deel 1 op 6: DT1', 'F0 41 10 00 03 12 00 40 01 11 06 28 F7',
    Hex(Mc303SetParam($10, Mc303VoiceReserveId(1), 0, 6)));
  Check('het adres van deel 9 is Voice Reserve deel 9',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $40, $01, $19]), lId, lPart), 'ja', 'nee') + ' ' +
    BoolToStr(lId = mpVoiceReserve9, 'deel 9', '?') + ' ' + IntToStr(lPart), 'ja deel 9 0');
  CheckSetRaises('Voice Reserve boven 28', Mc303VoiceReserveId(3), 0, 29);

  { Scale Tuning: per part 12 bytes op 00 40 1x 40..4B, 40H is 0 cent (MIDI Implementation blz. 109) }
  Check('Scale Tuning C deel 1', IntToHex(RolandAddr([$00, $40, $18, $40]), 8),
    IntToHex(Mc303Addr(mpScaleTuningC, 1), 8));
  Check('Scale Tuning B deel 1', IntToHex(RolandAddr([$00, $40, $18, $4B]), 8),
    IntToHex(Mc303Addr(mpScaleTuningB, 1), 8));
  Check('Scale Tuning A deel 10 (blok 19H)', IntToHex(RolandAddr([$00, $40, $19, $49]), 8),
    IntToHex(Mc303Addr(mpScaleTuningA, 10), 8));
  Check('12 noten in een opvraging', '12', IntToStr(Mc303RangeSize(mpScaleTuningC, mpScaleTuningB)));
  Check('0 cent is 40H', '64', IntToStr(Mc303Params[mpScaleTuningG].Default));
  Check('Scale Tuning E op -14 cent (32H): DT1', 'F0 41 10 00 03 12 00 40 18 44 32 32 F7',
    Hex(Mc303SetParam($10, mpScaleTuningE, 1, $40 - 14)));
  Check('het adres van Scale Tuning F# deel 1 geeft de parameter terug',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $40, $18, $46]), lId, lPart), 'ja', 'nee') + ' ' +
    BoolToStr(lId = mpScaleTuningFs, 'F#', '?') + ' ' + IntToStr(lPart), 'ja F# 1');
  CheckSetRaises('Scale Tuning boven +63 cent', mpScaleTuningC, 1, 128);
  lValue := 0;
  for lPart := 1 to MC303_PARTS do
    Inc(lValue, Mc303Params[Mc303VoiceReserveId(lPart)].Default);
  Check('de standaardwaarden tellen op tot 24 (hooguit 28)', '24', IntToStr(lValue));
  Check('lezen 40 09', IntToStr(64 * 128 + 9),
    IntToStr(Ord(Mc303ReadValue(mpToneNumber, B([$40, $09]), 0, lValue)) * lValue));
  Check('Tone Number standaard (CC00 64, PC 1)', '64 0', Format('%d %d', [Mc303Params[mpToneNumber].Default shr 7,
    Mc303Params[mpToneNumber].Default and 127]));
  Check('Tone Number bereik', '0..16383', Format('%d..%d', [Mc303Params[mpToneNumber].Min,
    Mc303Params[mpToneNumber].Max]));
  Check('reeks Tone Number t/m Rx. channel', '3',
    IntToStr(Mc303RangeSize(mpToneNumber, mpRxChannel)));

  { de standaardwaarden uit het handboek }
  lOk := True;
  for lId := mpRxPitchBend to mpRxSoft do
    if (Mc303Params[lId].Min <> 0) or (Mc303Params[lId].Max <> 1) or
       (Mc303Params[lId].Default <> 1) then lOk := False;
  Check('Rx. schakelaars: 0..1, standaard aan', 'True', BoolToStr(lOk, True));
  Check('key range', '0..127', Format('%d..%d', [Mc303Params[mpKeyRangeLow].Default,
    Mc303Params[mpKeyRangeHigh].Default]));
  Check('controllernummers', '16 17', Format('%d %d', [Mc303Params[mpCc1Number].Default,
    Mc303Params[mpCc2Number].Default]));
  Check('controllernummer bereik', '0..95', Format('%d..%d', [Mc303Params[mpCc1Number].Min,
    Mc303Params[mpCc1Number].Max]));
  Check('assign mode bereik', '0..2', Format('%d..%d', [Mc303Params[mpAssignMode].Min,
    Mc303Params[mpAssignMode].Max]));
  Check('fijne offset bereik', '8..248 128', Format('%d..%d %d', [Mc303Params[mpPitchOffsetFine].Min,
    Mc303Params[mpPitchOffsetFine].Max, Mc303Params[mpPitchOffsetFine].Default]));
  Check('mono/poly standaard poly', '1', IntToStr(Mc303Params[mpMonoPoly].Default));

  { een van de nieuwe parameters gaat als DT1 de deur uit: part 2, key range low = 36 }
  lData := Mc303SetParam($10, mpKeyRangeLow, 2, 36);
  Check('key range low deel 2', 'F0 41 10 00 03 12 00 40 1A 1D 24 65 F7', Hex(lData));
end;

{ De drum-setup: 00 41 <kaart * 16 + instelling 1..8> <noot>, voor MAP 1 en MAP 2 en noten 0..127. }
procedure TestDrum;
var
  lId: TMc303ParamId;
  lSlot, lFoundPart, lBad: Integer;
  lFound: TMc303ParamId;
  lRaised: Boolean;
begin
  { het voorbeeld uit het handboek: het level van noot 75 (D#5, Claves) in drumkaart 1 }
  Check('RQ1 level noot 75 kaart 1', 'F0 41 10 00 03 11 00 41 02 4B 00 00 00 01 71 F7',
    Hex(Mc303RequestParam($10, mpDrumLevel, Mc303DrumSlot(0, 75))));
  Check('level noot 75 kaart 2', IntToHex(RolandAddr([$00, $41, $12, $4B]), 8),
    IntToHex(Mc303Addr(mpDrumLevel, Mc303DrumSlot(1, 75)), 8));
  Check('play note number kaart 1 noot 0', IntToHex(RolandAddr([$00, $41, $01, $00]), 8),
    IntToHex(Mc303Addr(mpDrumPlayNote, 0), 8));
  Check('Rx. note on kaart 2 noot 127', IntToHex(RolandAddr([$00, $41, $18, $7F]), 8),
    IntToHex(Mc303Addr(mpDrumRxNoteOn, 255), 8));
  Check('plek van kaart 2 noot 5', '133', IntToStr(Mc303DrumSlot(1, 5)));

  { de volgorde van de instellingen volgt het adres }
  Check('play note = instelling 1', IntToHex(RolandAddr([$00, $41, $01, $10]), 8),
    IntToHex(Mc303Addr(mpDrumPlayNote, 16), 8));
  Check('assign group = instelling 3', IntToHex(RolandAddr([$00, $41, $03, $10]), 8),
    IntToHex(Mc303Addr(mpDrumAssignGroup, 16), 8));
  Check('panpot = instelling 4', IntToHex(RolandAddr([$00, $41, $04, $10]), 8),
    IntToHex(Mc303Addr(mpDrumPanpot, 16), 8));
  Check('reverb send = instelling 5', IntToHex(RolandAddr([$00, $41, $05, $10]), 8),
    IntToHex(Mc303Addr(mpDrumReverbSend, 16), 8));
  Check('chorus send = instelling 6', IntToHex(RolandAddr([$00, $41, $06, $10]), 8),
    IntToHex(Mc303Addr(mpDrumChorusSend, 16), 8));
  Check('Rx. note off = instelling 7', IntToHex(RolandAddr([$00, $41, $07, $10]), 8),
    IntToHex(Mc303Addr(mpDrumRxNoteOff, 16), 8));

  { opeenvolgende noten hebben opeenvolgende adressen: een reeks in een keer opvragen }
  Check('noten 11 t/m 119 liggen naast elkaar', IntToHex(Mc303Addr(mpDrumLevel, 119), 8),
    IntToHex(Mc303Addr(mpDrumLevel, 11) + 108, 8));

  { een drum-parameter gaat als DT1 de deur uit, met de kaart en de noot in het adres }
  Check('level 100 noot 36 kaart 1', 'F0 41 10 00 03 12 00 41 02 24 64 35 F7',
    Hex(Mc303SetParam($10, mpDrumLevel, Mc303DrumSlot(0, 36), 100)));

  { elk adres van elke drum-parameter komt bij zijn parameter en plek terug }
  lBad := 0;
  for lId := mpDrumPlayNote to mpDrumRxNoteOn do
  begin
    if Mc303Params[lId].Scope <> msDrum then Inc(lBad);
    for lSlot := 0 to MC303_MAX_SLOT do
      if not (Mc303FindParam(Mc303Addr(lId, lSlot), lFound, lFoundPart) and (lFound = lId) and
        (lFoundPart = lSlot)) then
        Inc(lBad);
  end;
  Check('alle drum-adressen zijn terug te vinden', '0', IntToStr(lBad));

  { adressen in het drumblok die geen parameter zijn }
  Check('instelling 0', 'False',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $41, $00, $10]), lFound, lFoundPart), True));
  Check('instelling 9', 'False',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $41, $09, $10]), lFound, lFoundPart), True));
  Check('kaart 3', 'False',
    BoolToStr(Mc303FindParam(RolandAddr([$00, $41, $21, $10]), lFound, lFoundPart), True));

  { buiten het bereik }
  lRaised := False;
  try
    Mc303Addr(mpDrumLevel, 256);
  except
    on ERolandSysEx do lRaised := True;
  end;
  Check('plek 256', 'True', BoolToStr(lRaised, True));
  lRaised := False;
  try
    Mc303DrumSlot(2, 0);
  except
    on ERolandSysEx do lRaised := True;
  end;
  Check('kaart 2 (derde)', 'True', BoolToStr(lRaised, True));
  CheckSetRaises('drum rx note boven 1', mpDrumRxNoteOn, 0, 2);

  { de bereiken }
  Check('level bereik', '0..127', Format('%d..%d', [Mc303Params[mpDrumLevel].Min, Mc303Params[mpDrumLevel].Max]));
  Check('Rx. note bereik', '0..1', Format('%d..%d', [Mc303Params[mpDrumRxNoteOn].Min, Mc303Params[mpDrumRxNoteOn].Max]));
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
  TestControllers;
  TestMixer2;
  TestDrum;

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
