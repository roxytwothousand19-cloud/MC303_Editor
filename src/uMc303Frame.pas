unit uMc303Frame;

{$mode objfpc}{$H+}

{ Het scherm van de MC-303-editor als frame, zodat dezelfde editor standalone in een eigen venster
  kan staan en als paneel in de VSR-880. Het frame opent zelf geen MIDI-poorten: wie het host
  luistert naar OnParamChange en stuurt het bericht, en meldt waarden van de MC-303 terug met
  SetParam.

  Nu: de secties delay/reverb en flanger/chorus (systeemparameters), met de bereiken uit
  uMc303Sysex. De rest komt stap voor stap erbij. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, uKnob, uKnobPaint, uMc303Sysex;

type
  { Een knop is verdraaid: AId is de parameter, AValue de nieuwe waarde. }
  TMc303ParamEvent = procedure(Sender: TObject; AId: TMc303ParamId; AValue: Integer) of object;

  TMc303Frame = class(TFrame)
    lblTitle: TLabel;
  private
    FKnobs: array[TMc303ParamId] of TKnob;
    FValues: array[TMc303ParamId] of TLabel;
    FOnParamChange: TMc303ParamEvent;
    function AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
      const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
    procedure KnobChange(Sender: TObject);
    procedure AddSectionTitle(const ACaption: string; ATop: Integer);
    procedure BuildReverbSection;
    procedure BuildChorusSection;
  public
    constructor Create(AOwner: TComponent); override;
    { Zet een waarde die van de MC-303 komt, zonder OnParamChange (anders stuurt de editor hem terug). }
    procedure SetParam(AId: TMc303ParamId; AValue: Integer);
    property OnParamChange: TMc303ParamEvent read FOnParamChange write FOnParamChange;
  end;

implementation

{$R *.lfm}

const
  cPanelGrey = $A4A0A0;              // het grijs van het oude programma (BGR)

constructor TMc303Frame.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := cPanelGrey;
  lblTitle.Font.Color := clWhite;
  BuildReverbSection;
  BuildChorusSection;
end;

function TMc303Frame.AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
  const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
var
  lCaption: TLabel;
  i: Integer;
begin
  Result := TKnob.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.Style := AStyle;
  with Mc303Params[AId] do
    Result.SetRange(Min, Max, Default);
  for i := 0 to High(ALabels) do
    Result.Labels.Add(ALabels[i]);
  Result.Value := Mc303Params[AId].Default;
  Result.Tag := Ord(AId);
  Result.OnChange := @KnobChange;
  FKnobs[AId] := Result;

  lCaption := TLabel.Create(Self);
  lCaption.Parent := Self;
  lCaption.Caption := ACaption;
  lCaption.Font.Color := clWhite;
  lCaption.Font.Style := [fsBold];
  lCaption.AutoSize := False;
  lCaption.Alignment := taCenter;
  lCaption.SetBounds(ALeft, ATop - 18, AWidth, 16);

  if AStyle = ksDial then
  begin
    // tot de LED-display er is: de waarde als gewone tekst onder de knop
    FValues[AId] := TLabel.Create(Self);
    FValues[AId].Parent := Self;
    FValues[AId].Font.Color := $2020E0;             // rood (BGR)
    FValues[AId].Font.Style := [fsBold];
    FValues[AId].AutoSize := False;
    FValues[AId].Alignment := taCenter;
    FValues[AId].SetBounds(ALeft, ATop + AHeight + 2, AWidth, 16);
    FValues[AId].Caption := IntToStr(Result.Value);
  end;
end;

procedure TMc303Frame.AddSectionTitle(const ACaption: string; ATop: Integer);
var
  lTitle: TLabel;
begin
  lTitle := TLabel.Create(Self);
  lTitle.Parent := Self;
  lTitle.Caption := ACaption;
  lTitle.Font.Color := clWhite;
  lTitle.Font.Style := [fsBold];
  lTitle.SetBounds(16, ATop, 200, 16);
end;

procedure TMc303Frame.BuildReverbSection;
const
  cTop = 86;
begin
  AddSectionTitle('delay / reverb', 44);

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

procedure TMc303Frame.BuildChorusSection;
const
  cTop = 232;
begin
  AddSectionTitle('flanger / chorus', 190);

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

procedure TMc303Frame.KnobChange(Sender: TObject);
var
  lId: TMc303ParamId;
  lValue: Integer;
begin
  lId := TMc303ParamId((Sender as TKnob).Tag);
  lValue := (Sender as TKnob).Value;
  if Assigned(FValues[lId]) then
    FValues[lId].Caption := IntToStr(lValue);
  if Assigned(FOnParamChange) then
    FOnParamChange(Self, lId, lValue);
end;

procedure TMc303Frame.SetParam(AId: TMc303ParamId; AValue: Integer);
begin
  if FKnobs[AId] = nil then Exit;
  FKnobs[AId].SetValueSilent(AValue);
  if Assigned(FValues[AId]) then
    FValues[AId].Caption := IntToStr(FKnobs[AId].Value);
end;

end.
