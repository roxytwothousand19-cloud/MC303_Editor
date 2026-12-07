program TestMidiChecks;

{$mode objfpc}{$H+}
{$APPTYPE CONSOLE}

{ Controleert de regels van de MIDI-pagina (uMc303MidiChecks): welke regels kloppen bij welke stand van
  de verbinding, de teksten en het vergelijken. Bouwen met FPC, vanuit deze map:
    fpc -Fu..\src -Fu..\..\RolandShared -FE..\.build -FU..\.build TestMidiChecks.pas }

uses
  SysUtils, uRolandMidiCheck, uMc303MidiChecks;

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

function OkRow(const AChecks: TMidiChecks): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(AChecks) do
    if AChecks[i].Ok then Result := Result + '1' else Result := Result + '0';
end;

var
  lStatus: TMidiStatus;
  lA, lB: TMidiChecks;
begin
  FillChar(lStatus, SizeOf(lStatus), 0);
  lStatus.DeviceId := $10;
  lStatus.ModelId := 3;

  // niets gekozen, niet verbonden
  lA := BuildMidiChecks(lStatus);
  Check('vier regels', '4', IntToStr(Length(lA)));
  Check('niets klopt', '0000', OkRow(lA));
  Check('niets gekozen', 'no port selected', lA[MIDI_CHECK_PORT].Detail);
  Check('de samenvatting zegt dat het nog niet kan', 'THE MC-303 CANNOT BE CONTROLLED YET', MidiChecksSummary(lA));
  Check('niet alles klopt', 'False', B(MidiChecksAllOk(lA)));
  Check('alle regels zijn aan te klikken', 'True', B(lA[0].Clickable and lA[1].Clickable and lA[2].Clickable and lA[3].Clickable));

  // poorten gekozen, nog niet verbonden
  lStatus.InName := 'USB MIDI';
  lStatus.OutName := 'USB MIDI';
  lA := BuildMidiChecks(lStatus);
  Check('de poortnamen staan op een regel', 'IN: USB MIDI   OUT: USB MIDI', lA[MIDI_CHECK_PORT].Detail);
  Check('nog steeds niets', '0000', OkRow(lA));

  // verbonden, nog niets verstuurd of ontvangen
  lStatus.Connected := True;
  lA := BuildMidiChecks(lStatus);
  Check('verbonden: alleen de poort klopt', '1000', OkRow(lA));

  // verstuurd, niets ontvangen
  lStatus.TxCount := 20;
  lA := BuildMidiChecks(lStatus);
  Check('verstuurd: poort en TX', '1100', OkRow(lA));
  Check('niets ontvangen: de RX-regel legt uit wat je moet doen', 'True',
    B(Pos('Nothing was received', lA[MIDI_CHECK_RX].Fix) = 1));

  // ontvangen, geen antwoord
  lStatus.RxCount := 3;
  lA := BuildMidiChecks(lStatus);
  Check('ontvangen: poort, TX en RX', '1110', OkRow(lA));

  // tijdens een test
  lStatus.Testing := True;
  lA := BuildMidiChecks(lStatus);
  Check('tijdens de test staat er Testing...', 'Testing...', lA[MIDI_CHECK_ANSWER].Detail);
  lStatus.Testing := False;

  // de MC-303 antwoordt
  lStatus.Answered := True;
  lA := BuildMidiChecks(lStatus);
  Check('antwoord: alles klopt', '1111', OkRow(lA));
  Check('alles klopt', 'True', B(MidiChecksAllOk(lA)));
  Check('Device ID en Model in hex', 'Device ID 10   Model 03', lA[MIDI_CHECK_ANSWER].Detail);
  Check('de samenvatting zegt dat het klaar is', 'ALL SETTINGS OK - YOU CAN USE THE OTHER PAGES', MidiChecksSummary(lA));

  // een antwoord zonder verbinding telt niet
  lStatus.Connected := False;
  lA := BuildMidiChecks(lStatus);
  Check('zonder verbinding klopt niets', '0000', OkRow(lA));

  // een fout van het openen komt in de uitleg
  lStatus.Error := 'Cannot open port';
  lA := BuildMidiChecks(lStatus);
  Check('de fout staat bij de poort', 'True', B(Pos('Cannot open port', lA[MIDI_CHECK_PORT].Fix) = 1));
  lStatus.Error := '';

  // vergelijken
  lStatus.Connected := True;
  lA := BuildMidiChecks(lStatus);
  lB := BuildMidiChecks(lStatus);
  Check('dezelfde stand geeft dezelfde regels', 'True', B(MidiChecksEqual(lA, lB)));
  lStatus.RxCount := 0;
  lB := BuildMidiChecks(lStatus);
  Check('een andere uitslag is anders', 'False', B(MidiChecksEqual(lA, lB)));
  SetLength(lB, 3);
  Check('een ander aantal is anders', 'False', B(MidiChecksEqual(lA, lB)));
  SetLength(lB, 0);
  Check('geen regels klopt nooit', 'False', B(MidiChecksAllOk(lB)));

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  if gFails > 0 then Halt(1);
end.
