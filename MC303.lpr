program MC303;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Interfaces, // de LCL-widgetset
  Forms, uMainForm, uMc303Frame, uMc303Sysex, uRolandWatch,
  uChoiceBox, uEnvelopeModel, uEnvelopeView, uFaderModel, uFaderPaint, uFader, uGlassButton,
  uKnobModel, uKnobPaint, uKnob, uLedSwitch, uRolandMidiView, uScaler, uSegDisplay, uSegModel,
  uSegPaint, RtMidi, uRolandChannel, uRolandConnection, uRolandPaths, uRolandMidiCheck, uRolandSysEx,
  uMc303CopyDialog, uMc303Drums, uMc303PageDrum, uMc303PageEffects, uMc303PageLfo,
  uMc303PageMixer1, uMc303PageMixer2, uMc303Page, uMc303PagePatterns, uMc303PageScale,
  uMc303Patterns, uMc303Registry, uMc303Settings, uMc303Tones;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
