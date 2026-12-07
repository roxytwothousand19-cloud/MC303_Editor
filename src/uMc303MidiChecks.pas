unit uMc303MidiChecks;

{$mode objfpc}{$H+}

{ De regels van de MIDI-pagina, op dezelfde manier als het MIDI-tabblad van de VSR-880: per instelling
  een regel met wat er nu staat, hoe je het oplost en of het klopt. Hier worden alleen teksten van de
  stand van de verbinding gemaakt (geen scherm en geen MIDI), zodat dit met gewone FPC te testen is.
  De stand levert het hoofdvenster (of de host); de pagina (uMc303PageMidi) tekent ze. }

interface

uses
  uRolandMidiCheck;

type
  { De gedeelde regels (zie uRolandMidiCheck), hier ook onder dezelfde namen. }
  TMidiCheck = uRolandMidiCheck.TMidiCheck;
  TMidiChecks = uRolandMidiCheck.TMidiChecks;

  { Wat de verbinding nu weet. }
  TMidiStatus = record
    InName: string;                    // de gekozen ingang en uitgang ('' = geen)
    OutName: string;
    Connected: Boolean;                // beide poorten zijn open
    TxCount: Integer;                  // aantal verstuurde en ontvangen berichten
    RxCount: Integer;
    Answered: Boolean;                 // de MC-303 heeft iets teruggestuurd
    Testing: Boolean;                  // er loopt een test
    DeviceId: Integer;                 // de Device ID waarmee we vragen (hex in de tekst)
    ModelId: Integer;
    Error: string;                     // waarom verbinden mislukte ('' = geen fout)
  end;

const
  MIDI_CHECK_PORT = 0;                 // de plek van de regels
  MIDI_CHECK_TX = 1;
  MIDI_CHECK_RX = 2;
  MIDI_CHECK_ANSWER = 3;
  MIDI_CHECK_COUNT = 4;
  MC303_MIDI_OK_TEXT = 'ALL SETTINGS OK - YOU CAN USE THE OTHER PAGES';
  MC303_MIDI_NOT_OK_TEXT = 'THE MC-303 CANNOT BE CONTROLLED YET';

{ Maakt de regels van de pagina uit de stand. }
function BuildMidiChecks(const AStatus: TMidiStatus): TMidiChecks;
{ De eindmelding onder de regels. }
function MidiChecksSummary(const AChecks: TMidiChecks): string;

implementation

uses
  SysUtils;

function BuildMidiChecks(const AStatus: TMidiStatus): TMidiChecks;
begin
  SetLength(Result, MIDI_CHECK_COUNT);

  with Result[MIDI_CHECK_PORT] do
  begin
    Caption := 'MIDI port';
    if AStatus.InName + AStatus.OutName = '' then
      Detail := 'no port selected'
    else
      Detail := 'IN: ' + AStatus.InName + '   OUT: ' + AStatus.OutName;
    if AStatus.Error <> '' then
      Fix := AStatus.Error + '|Click here to choose another port.'
    else if AStatus.Connected then
      Fix := 'Click here to choose another port.|The MC-303 shows up as your MIDI interface.'
    else
      Fix := 'Click here to connect with this port. Click again to|choose another one. The MC-303 shows up as your MIDI interface.';
    Ok := AStatus.Connected;
    Clickable := True;
  end;

  with Result[MIDI_CHECK_TX] do
  begin
    Caption := 'MIDI OUT (TX) open';
    if AStatus.Testing then
      Detail := 'Testing...'
    else
      Detail := 'Click here to test';
    if not AStatus.Connected then
      Fix := 'This port has no output. Click the port line|to try another one, or connect the MC-303.'
    else
      Fix := 'Nothing was sent yet. Click here to test.';
    Ok := AStatus.Connected and (AStatus.TxCount > 0);
    Clickable := True;
  end;

  with Result[MIDI_CHECK_RX] do
  begin
    Caption := 'MIDI IN (RX) open';
    if AStatus.Testing then
      Detail := 'Testing...'
    else
      Detail := 'Click here to test';
    if not AStatus.Connected then
      Fix := 'This port has no input. Click the port line|to try another one, or connect the MC-303.'
    else
      Fix := 'Nothing was received on this port. Is the MC-303 on|and the cable connected? Click the port line to try another.';
    Ok := AStatus.Connected and (AStatus.RxCount > 0);
    Clickable := True;
  end;

  with Result[MIDI_CHECK_ANSWER] do
  begin
    Caption := 'MC-303 answers (Device ID / Model)';
    Ok := AStatus.Connected and AStatus.Answered;
    if Ok then
      Detail := Format('Device ID %.2x   Model %.2x', [AStatus.DeviceId, AStatus.ModelId])
    else if AStatus.Testing then
      Detail := 'Testing...'
    else
      Detail := 'Click here to test';
    Fix := 'No answer from the MC-303. Check the cable and that the unit is on|(Device ID ' +
      Format('%.2x', [AStatus.DeviceId]) + ' is what the unit has by default).';
    Clickable := True;
  end;
end;

function MidiChecksSummary(const AChecks: TMidiChecks): string;
begin
  if MidiChecksAllOk(AChecks) then
    Result := MC303_MIDI_OK_TEXT
  else
    Result := MC303_MIDI_NOT_OK_TEXT;
end;

end.
