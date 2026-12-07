program ListMidiPorts;

{$MODE Delphi}
{$APPTYPE CONSOLE}

{ Controleert dat de gedeelde RtMidi (RolandShared\rtmidi) laadt en de MIDI-poorten ziet.
  Bouwen met FPC, vanuit deze map:
    fpc -Fu..\..\RolandShared\rtmidi\rtmidi-dll -FE..\.build -FU..\.build ListMidiPorts.pas
  De exe staat in ..\.build; de DLL wordt gezocht in RolandShared\rtmidi\rtmidi-dll\Win32. }

uses
  SysUtils, RtMidi;

var
  lIn: TRtMidiInput;
  lOut: TRtMidiOutput;
  i: Integer;
begin
  try
    WriteLn('RtMidi ', RtMidiVersion);
    lIn := TRtMidiInput.Create('MC303 test');
    lOut := TRtMidiOutput.Create('MC303 test');
    try
      WriteLn('MIDI-ingangen: ', lIn.PortCount);
      for i := 0 to lIn.PortCount - 1 do
        WriteLn('  ', i, ': ', lIn.PortName(i));
      WriteLn('MIDI-uitgangen: ', lOut.PortCount);
      for i := 0 to lOut.PortCount - 1 do
        WriteLn('  ', i, ': ', lOut.PortName(i));
    finally
      lIn.Free;
      lOut.Free;
    end;
  except
    on E: Exception do
    begin
      WriteLn('FOUT: ', E.Message);
      Halt(1);
    end;
  end;
end.
