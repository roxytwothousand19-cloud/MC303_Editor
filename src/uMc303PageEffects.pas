unit uMc303PageEffects;

{$mode objfpc}{$H+}

{ De pagina "sys-effects": delay/reverb en flanger/chorus, de master tune en de voice reserve van de
  16 parts (allemaal systeemparameters). }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, uKnobPaint, uMc303Sysex, uMc303Registry, uMc303Page;

type
  TEffectsPage = class(TMc303Page)
  private
    FTuneText: TLabel;
    FVoiceTotal: TLabel;
    procedure BuildReverb;
    procedure BuildChorus;
    procedure BuildTuning;
    procedure BuildVoices;
    procedure UpdateTexts;
  protected
    procedure Build; override;
  public
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); override;
  end;

implementation

{$R *.lfm}

procedure TEffectsPage.Build;
begin
  BuildReverb;
  BuildChorus;
  BuildTuning;
  BuildVoices;
  UpdateTexts;
end;

{ De master tune: de knop loopt van 24 tot 2024 (400H is 0 cent); elke stap is 0,1 cent. }
procedure TEffectsPage.BuildTuning;
begin
  with Registry do
  begin
    AddMaster(mpMasterTune, 16, 366, 'master tune');
    FTuneText := AddLabel(16, 398, 150, '', False, taLeftJustify, 8);
  end;
end;

{ De voice reserve: voor elk part het aantal noten dat het minstens mag spelen, samen hooguit 28. }
procedure TEffectsPage.BuildVoices;
const
  cLeft = 186;
  cStep = 44;
var
  lPart: Integer;
begin
  with Registry do
  begin
    AddTitle(cLeft, 326, 16 * cStep, 'voice reserve');
    for lPart := 1 to MC303_PARTS do
    begin
      AddHead(cLeft + (lPart - 1) * cStep, 344, cStep - 2, 'part ' + IntToStr(lPart), 7, False);
      AddCell(Mc303VoiceReserveId(lPart), 0, cLeft + (lPart - 1) * cStep + (cStep - 22) div 2 - 1, 364, 22);
    end;
    FVoiceTotal := AddLabel(cLeft, 414, 16 * cStep, '', True, taLeftJustify, 8);
    AddLabel(cLeft, 432, 16 * cStep,
      'The number of notes a part can always play. All parts together can reserve at most 28 (the polyphony of the MC-303).',
      False, taLeftJustify, 8);
  end;
end;

{ De teksten die uit waarden volgen: de master tune in cent en het totaal van de voice reserve. }
procedure TEffectsPage.UpdateTexts;
var
  lTune, lPart, lTotal: Integer;
  lSign: string;
begin
  lTune := Registry.CachedValue(mpMasterTune, 0) - $400;          // in tienden van een cent
  if lTune < 0 then lSign := '-' else lSign := '+';
  FTuneText.Caption := Format('%s%d.%d cent', [lSign, Abs(lTune) div 10, Abs(lTune) mod 10]);
  lTotal := 0;
  for lPart := 1 to MC303_PARTS do
    Inc(lTotal, Registry.CachedValue(Mc303VoiceReserveId(lPart), 0));
  if lTotal > 28 then
    FVoiceTotal.Caption := Format('total %d of 28: too many, the MC-303 cannot reserve more than 28', [lTotal])
  else
    FVoiceTotal.Caption := Format('total %d of 28', [lTotal]);
end;

procedure TEffectsPage.ValuesChanged(AId: TMc303ParamId; APart: Integer);
begin
  if (AId = mpMasterTune) or ((AId >= mpVoiceReserve10) and (AId <= mpVoiceReserve16)) then
    UpdateTexts;
end;

procedure TEffectsPage.BuildReverb;
const
  cTop = 46;
begin
  with Registry do
  begin
    AddTitle(16, 4, 784, 'delay / reverb');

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
    AddTitle(16, 150, 784, 'flanger / chorus');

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
