program TestMc303Tones;

{$MODE Delphi}
{$APPTYPE CONSOLE}

{ Controleert de toonlijst (uMc303Tones): de tellingen per bank, de structuur van de nummering en
  drie tonen die de Roland-notities "Advanced MIDI Programming with the MC-303" met hun bankgetal
  en programmanummer noemen. Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -FE..\.build -FU..\.build TestMc303Tones.pas }

uses
  SysUtils, uMc303Tones;

const
  // het aantal tonen per bank volgens de laatste toonnummers in de Tone List
  cBankCount: array[1..MC303_BANKS] of Integer = (
    35, 40, 9, 8, 33, 13, 12, 17, 10, 11, 12, 10, 10, 11, 9, 22, 4, 26, 24, 26, 15, 19, 19, 7, 7,
    10, 16, 6, 7);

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
  i, j, lBank, lCount, lPcSeen: Integer;
  lCounts: array[1..MC303_BANKS] of Integer;
  lDup, lGaps, lRange: Integer;
  lWant: Integer;
  lLastPc: Integer;
begin
  { tellingen }
  Check('aantal tonen', '448', IntToStr(Length(Mc303Tones)));
  for i := 1 to MC303_BANKS do lCounts[i] := 0;
  for i := Low(Mc303Tones) to High(Mc303Tones) do
    Inc(lCounts[Mc303Tones[i].Bank]);
  for lBank := 1 to MC303_BANKS do
    Check(Format('bank %d (%s)', [lBank, Mc303BankName[lBank]]), IntToStr(cBankCount[lBank]),
      IntToStr(lCounts[lBank]));
  lCount := 0;
  for lBank := 1 to MC303_BANKS do Inc(lCount, cBankCount[lBank]);
  Check('de tellingen tellen op tot het totaal', '448', IntToStr(lCount));

  { elk paar (bankgetal, programmanummer) komt hoogstens een keer voor }
  lDup := 0;
  for i := Low(Mc303Tones) to High(Mc303Tones) do
    for j := i + 1 to High(Mc303Tones) do
      if (Mc303Tones[i].Cc0 = Mc303Tones[j].Cc0) and (Mc303Tones[i].Pc = Mc303Tones[j].Pc) then
      begin
        Inc(lDup);
        WriteLn('  dubbel: ', Mc303Tones[i].Pc, '/', Mc303Tones[i].Cc0, ' ', Mc303Tones[i].Name,
          ' en ', Mc303Tones[j].Name);
      end;
  Check('geen dubbele nummers', '0', IntToStr(lDup));

  { per programmanummer lopen de bankgetallen op vanaf 64, zonder gaten }
  lGaps := 0;
  lLastPc := -1;
  lWant := 64;
  for i := Low(Mc303Tones) to High(Mc303Tones) do
  begin
    if Mc303Tones[i].Pc <> lLastPc then
    begin
      lLastPc := Mc303Tones[i].Pc;
      lWant := 64;
    end;
    if Mc303Tones[i].Cc0 <> lWant then
    begin
      Inc(lGaps);
      WriteLn('  gat: ', Mc303Tones[i].Pc, '/', Mc303Tones[i].Cc0, ' ', Mc303Tones[i].Name);
    end;
    lWant := Mc303Tones[i].Cc0 + 1;
  end;
  Check('bankgetallen opeenvolgend per programma', '0', IntToStr(lGaps));

  { de nummers liggen in het bereik van de MC-303, en een programma hoort bij een bank }
  lRange := 0;
  lPcSeen := 0;
  for i := Low(Mc303Tones) to High(Mc303Tones) do
  begin
    if (Mc303Tones[i].Pc < 1) or (Mc303Tones[i].Pc > 128) or (Mc303Tones[i].Cc0 < 64) or
       (Mc303Tones[i].Cc0 > 127) or (Mc303Tones[i].Name = '') then
      Inc(lRange);
    if (i > 0) and (Mc303Tones[i].Pc < Mc303Tones[i - 1].Pc) then Inc(lPcSeen);
  end;
  Check('nummers en namen in bereik', '0', IntToStr(lRange));
  Check('programmanummers lopen op door de lijst', '0', IntToStr(lPcSeen));
  lPcSeen := 0;
  for i := 1 to High(Mc303Tones) do
    if (Mc303Tones[i].Bank < Mc303Tones[i - 1].Bank) then Inc(lPcSeen);
  Check('banken lopen op door de lijst', '0', IntToStr(lPcSeen));

  { drie tonen uit de Roland-notities: "101 Bass 1" = CC00 64 en PC 10, "12str.Guitar" = CC00 65 en
    PC 58, "Sky Vox" = CC00 71 en PC 35 }
  Check('101 Bass 1', '101 Bass 1', Mc303ToneName(64, 10));
  Check('12str.Guitar', '12str.Guitar', Mc303ToneName(65, 58));
  Check('Sky Vox', 'Sky Vox', Mc303ToneName(71, 35));

  { de standaard (CC00 64, PC 1) is de eerste toon }
  Check('standaard toon', 'Lead TB 1', Mc303ToneName(64, 1));
  Check('de standaardwaarde van het Tone Number-register', '8192', IntToStr(Mc303ToneValue(64, 1)));

  { waarde <-> bankgetal en programma }
  Check('waarde van 101 Bass 1', IntToStr(64 * 128 + 9), IntToStr(Mc303ToneValue(64, 10)));
  Check('CC0 uit de waarde', '65', IntToStr(Mc303ToneCc0(Mc303ToneValue(65, 58))));
  Check('PC uit de waarde', '58', IntToStr(Mc303TonePc(Mc303ToneValue(65, 58))));
  Check('laatste toon (127/70)', '606 BD Kit', Mc303ToneName(70, 127));
  Check('onbekend nummer', '', Mc303ToneName(100, 5));

  { de ritmesets: HipHop = PC 81, House = PC 41, Techno Set2 = PC 57 (Roland-notities) }
  Check('aantal ritmesets', '12', IntToStr(Length(Mc303RhythmSets)));
  Check('HipHop Set', 'HipHop Set', Mc303RhythmSetName(81));
  Check('House Set', 'House Set', Mc303RhythmSetName(41));
  Check('Techno Set2', 'Techno Set2', Mc303RhythmSetName(57));
  Check('TR909 Set', 'TR909 Set', Mc303RhythmSetName(1));
  Check('PC zonder ritmeset', '', Mc303RhythmSetName(2));

  { de tekst voor een part }
  Check('tekst van een toon', 'Sky Vox', Mc303ToneText(Mc303ToneValue(71, 35), False));
  Check('tekst van een ritmepart', 'House Set', Mc303ToneText(Mc303ToneValue(64, 41), True));
  Check('tekst zonder naam', 'CC0 100 / PC 5', Mc303ToneText(Mc303ToneValue(100, 5), False));
  Check('ritmepart zonder naam', 'CC0 64 / PC 2', Mc303ToneText(Mc303ToneValue(64, 2), True));

  { notennamen: de voorbeelden uit de Roland-notities (bass drum C2 = 36, snare D2 = 38, hi-hat F#2
    = 42, cymbal C#3 = 49) en de uiteinden }
  Check('36', 'C2', Mc303NoteName(36));
  Check('38', 'D2', Mc303NoteName(38));
  Check('42', 'F#2', Mc303NoteName(42));
  Check('49', 'C#3', Mc303NoteName(49));
  Check('60 (middelste C)', 'C4', Mc303NoteName(60));
  Check('0', 'C-1', Mc303NoteName(0));
  Check('11', 'B-1', Mc303NoteName(11));
  Check('12 (de eerste ritme-noot, C0)', 'C0', Mc303NoteName(12));
  Check('119', 'B8', Mc303NoteName(119));
  Check('127', 'G9', Mc303NoteName(127));
  Check('buiten het bereik (-1)', '', Mc303NoteName(-1));
  Check('buiten het bereik (128)', '', Mc303NoteName(128));

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
