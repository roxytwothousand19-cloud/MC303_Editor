unit uMc303PageEffects;

{$mode objfpc}{$H+}

{ De pagina "sys-effects": delay/reverb en flanger/chorus (systeemparameters). }

interface

uses
  Classes, SysUtils, Forms, Controls, uKnobPaint, uMc303Sysex, uMc303Registry, uMc303Page;

type
  TEffectsPage = class(TMc303Page)
  protected
    procedure Build; override;
  private
    procedure BuildReverb;
    procedure BuildChorus;
  end;

implementation

{$R *.lfm}

procedure TEffectsPage.Build;
begin
  BuildReverb;
  BuildChorus;
end;

procedure TEffectsPage.BuildReverb;
const
  cTop = 46;
begin
  with Registry do
  begin
    AddLabel(16, 4, 200, 'delay / reverb', True, taLeftJustify);

    AddKnob(mpReverbMacro, 16, cTop, ksSelector, 'reverb macro',
      ['Room 1', 'Room 2', 'Room 3', 'Hall 1', 'Hall 2', 'Plate', 'Delay', 'Panning Delay'],
      220, 76);
    AddKnob(mpReverbCharacter, 250, cTop, ksSelector, 'character',
      ['0', '1', '2', '3', '4', '5', '6', '7'], 100, 76);
    AddKnob(mpReverbPreLpf, 360, cTop, ksSelector, 'pre-LPF',
      ['0', '1', '2', '3', '4', '5', '6', '7'], 100, 76);
    AddKnob(mpReverbLevel, 490, cTop + 14, ksDial, 'level', [], 56, 44);
    AddKnob(mpReverbTime, 556, cTop + 14, ksDial, 'time', [], 56, 44);
    AddKnob(mpReverbDelayFeedback, 622, cTop + 14, ksDial, 'feedback', [], 56, 44);
    AddKnob(mpReverbSendToChorus, 688, cTop + 14, ksDial, 'to chorus', [], 56, 44);
  end;
end;

procedure TEffectsPage.BuildChorus;
const
  cTop = 192;
begin
  with Registry do
  begin
    AddLabel(16, 150, 200, 'flanger / chorus', True, taLeftJustify);

    AddKnob(mpChorusMacro, 16, cTop, ksSelector, 'chorus macro',
      ['Chorus 1', 'Chorus 2', 'Chorus 3', 'Chorus 4', 'Feedback chorus', 'Flanger',
       'Short Delay', 'Short Delay (FB)'],
      240, 76);
    AddKnob(mpChorusPreLpf, 270, cTop, ksSelector, 'pre-LPF',
      ['0', '1', '2', '3', '4', '5', '6', '7'], 100, 76);
    AddKnob(mpChorusLevel, 390, cTop + 14, ksDial, 'level', [], 56, 44);
    AddKnob(mpChorusFeedback, 456, cTop + 14, ksDial, 'feedback', [], 56, 44);
    AddKnob(mpChorusDelay, 522, cTop + 14, ksDial, 'delay', [], 56, 44);
    AddKnob(mpChorusRate, 588, cTop + 14, ksDial, 'rate', [], 56, 44);
    AddKnob(mpChorusDepth, 654, cTop + 14, ksDial, 'depth', [], 56, 44);
    AddKnob(mpChorusSendToReverb, 720, cTop + 14, ksDial, 'to reverb', [], 56, 44);
  end;
end;

end.
