unit uMc303Frame;

{$mode objfpc}{$H+}

{ Het scherm van de MC-303-editor als frame, zodat dezelfde editor standalone in een eigen venster
  kan staan en als paneel in de VSR-880. Het frame opent zelf geen MIDI-poorten: wie het host
  luistert naar OnParamChange en stuurt het bericht, en meldt waarden van de MC-303 terug met
  SetParam.

  Bovenin staan de titel, een display met de laatst gewijzigde waarde en de keuzeknop voor de
  pagina. De pagina's:
    sys-effects     delay/reverb en flanger/chorus (systeemparameters);
    mixer setup 1   per part (1..16): aan/uit, level, pan, cutoff, resonance, attack, decay,
                    release, vibrato rate/depth/delay en de sends naar chorus en reverb.
  De bereiken komen uit uMc303Sysex. De rest komt stap voor stap erbij.

  De delen heten hier 1..16 en zijn de MIDI-kanalen van de sound module-modus. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, uKnob, uKnobPaint,
  uSegDisplay, uLedSwitch, uMc303Sysex;

type
  { Een knop of schakelaar is veranderd: AId is de parameter, APart het deel (0 = een
    systeemparameter), AValue de nieuwe waarde. }
  TMc303ParamEvent = procedure(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer) of object;

  TMc303Frame = class(TFrame)
    lblTitle: TLabel;
  private
    FKnobs: array[TMc303ParamId, 0..MC303_PARTS] of TKnob;
    FValues: array[TMc303ParamId, 0..MC303_PARTS] of TSegDisplay;
    FSwitches: array[TMc303ParamId, 0..MC303_PARTS] of TLedSwitch;
    FHeader: TPanel;
    FPages: array[0..1] of TPanel;
    FPageKnob: TKnob;
    FValueName: TLabel;
    FValueDisplay: TSegDisplay;
    FBuildParent: TWinControl;
    FOnParamChange: TMc303ParamEvent;
    function CreateKnob(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight: Integer;
      AStyle: TKnobStyle; const ALabels: array of string): TKnob;
    function AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
      const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
    function AddLabel(ALeft, ATop, AWidth: Integer; const ACaption: string; ABold: Boolean = True;
      AAlignment: TAlignment = taCenter; ASize: Integer = 0): TLabel;
    function NewPage: TPanel;
    procedure Changed(AId: TMc303ParamId; APart, AValue: Integer);
    procedure KnobChange(Sender: TObject);
    procedure SwitchChange(Sender: TObject);
    procedure PageChange(Sender: TObject);
    procedure BuildHeader;
    procedure BuildEffectsPage;
    procedure BuildReverbSection;
    procedure BuildChorusSection;
    procedure BuildMixerPage;
  public
    constructor Create(AOwner: TComponent); override;
    { Zet een waarde die van de MC-303 komt, zonder OnParamChange (anders stuurt de editor hem
      terug). APart is 0 voor een systeemparameter, anders 1..16. }
    procedure SetParam(AId: TMc303ParamId; APart, AValue: Integer);
    property OnParamChange: TMc303ParamEvent read FOnParamChange write FOnParamChange;
  end;

implementation

{$R *.lfm}

const
  cPanelGrey = $A4A0A0;              // het grijs van het oude programma (BGR)
  cTagPartBits = 32;                 // Tag = parameter * 32 + deel

constructor TMc303Frame.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := cPanelGrey;
  BuildHeader;
  BuildEffectsPage;
  BuildMixerPage;
  PageChange(nil);
end;

function TMc303Frame.AddLabel(ALeft, ATop, AWidth: Integer; const ACaption: string; ABold: Boolean;
  AAlignment: TAlignment; ASize: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := FBuildParent;
  Result.AutoSize := False;
  Result.Alignment := AAlignment;
  Result.Caption := ACaption;
  Result.Font.Color := clWhite;
  if ABold then
    Result.Font.Style := [fsBold];
  if ASize > 0 then
    Result.Font.Size := ASize;
  Result.SetBounds(ALeft, ATop, AWidth, 16);
end;

function TMc303Frame.NewPage: TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := Self;
  Result.Align := alClient;
  Result.BevelOuter := bvNone;
  Result.ParentColor := False;
  Result.Color := cPanelGrey;
  FBuildParent := Result;
end;

procedure TMc303Frame.BuildHeader;
begin
  FHeader := TPanel.Create(Self);
  FHeader.Parent := Self;
  FHeader.Align := alTop;
  FHeader.Height := 76;
  FHeader.BevelOuter := bvNone;
  FHeader.ParentColor := False;
  FHeader.Color := cPanelGrey;
  FBuildParent := FHeader;

  lblTitle.Parent := FHeader;
  lblTitle.Font.Color := clWhite;
  lblTitle.SetBounds(16, 28, 200, 16);

  AddLabel(300, 10, 320, 'value', True, taLeftJustify);
  FValueName := AddLabel(342, 10, 320, '', False, taLeftJustify);
  FValueDisplay := TSegDisplay.Create(Self);
  FValueDisplay.Parent := FHeader;
  FValueDisplay.Digits := 3;
  FValueDisplay.Height := 30;
  FValueDisplay.Width := 70;
  FValueDisplay.SetBounds(300, 32, 70, 30);

  // de keuzeknop voor de pagina, rechtsboven zoals in het oude programma
  FPageKnob := TKnob.Create(Self);
  FPageKnob.Parent := FHeader;
  FPageKnob.SetBounds(660, 2, 230, 72);
  FPageKnob.Style := ksSelector;
  FPageKnob.SetRange(0, 1, 0);
  FPageKnob.Labels.Add('sys-effects');
  FPageKnob.Labels.Add('mixer setup 1');
  FPageKnob.OnChange := @PageChange;
end;

procedure TMc303Frame.PageChange(Sender: TObject);
var
  i: Integer;
begin
  for i := Low(FPages) to High(FPages) do
    FPages[i].Visible := (i = FPageKnob.Value);
end;

function TMc303Frame.CreateKnob(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight: Integer;
  AStyle: TKnobStyle; const ALabels: array of string): TKnob;
var
  i: Integer;
begin
  Result := TKnob.Create(Self);
  Result.Parent := FBuildParent;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.Style := AStyle;
  with Mc303Params[AId] do
    Result.SetRange(Min, Max, Default);
  for i := 0 to High(ALabels) do
    Result.Labels.Add(ALabels[i]);
  Result.Value := Mc303Params[AId].Default;
  Result.Tag := Ord(AId) * cTagPartBits + APart;
  Result.OnChange := @KnobChange;
  FKnobs[AId, APart] := Result;
end;

function TMc303Frame.AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
  const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
begin
  Result := CreateKnob(AId, 0, ALeft, ATop, AWidth, AHeight, AStyle, ALabels);
  AddLabel(ALeft, ATop - 18, AWidth, ACaption);
  if AStyle = ksDial then
  begin
    // de waarde op een LED-display onder de knop (drie cijfers, zoals de 0-127 van de MC-303)
    FValues[AId, 0] := TSegDisplay.Create(Self);
    FValues[AId, 0].Parent := FBuildParent;
    FValues[AId, 0].Digits := 3;
    FValues[AId, 0].Left := ALeft + (AWidth - FValues[AId, 0].Width) div 2;
    FValues[AId, 0].Top := ATop + AHeight + 4;
    FValues[AId, 0].Value := Result.Value;
  end;
end;

{ ---- de pagina's ---- }

procedure TMc303Frame.BuildEffectsPage;
begin
  FPages[0] := NewPage;
  BuildReverbSection;
  BuildChorusSection;
end;

procedure TMc303Frame.BuildReverbSection;
const
  cTop = 46;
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

procedure TMc303Frame.BuildChorusSection;
const
  cTop = 192;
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

procedure TMc303Frame.BuildMixerPage;
const
  cCols = 12;
  cRowTop = 40;
  cRowHeight = 24;
  cKnob = 22;
  cColId: array[0..cCols - 1] of TMc303ParamId = (
    mpPartLevel, mpPartPan, mpToneCutoff, mpToneResonance, mpToneAttack, mpToneDecay,
    mpToneRelease, mpToneVibratoRate, mpToneVibratoDepth, mpToneVibratoDelay, mpChorusSend,
    mpReverbSend);
  cColX: array[0..cCols - 1] of Integer = (84, 120, 172, 208, 264, 300, 336, 392, 428, 464, 520, 556);
  cColHead: array[0..cCols - 1] of string = (
    'level', 'pan', 'cutoff', 'res', 'attack', 'decay', 'release', 'rate', 'depth', 'delay',
    'chorus', 'reverb');
  cGroups = 6;
  cGroupFrom: array[0..cGroups - 1] of Integer = (0, 1, 2, 4, 7, 10);
  cGroupTo: array[0..cGroups - 1] of Integer = (0, 1, 3, 6, 9, 11);
  cGroupText: array[0..cGroups - 1] of string = (
    'volume', 'pan', 'TVF', 'TVF / TVA envelope', 'vibrato', 'send level');
var
  lPart, i, lY, lLeft, lRight, lWidth: Integer;
begin
  FPages[1] := NewPage;

  AddLabel(0, 4, 42, 'part', True, taCenter);
  AddLabel(44, 4, 28, 'on', True, taCenter);
  for i := 0 to cGroups - 1 do
  begin
    // het kopje midden boven zijn kolommen, zo breed als de tekst nodig heeft
    lLeft := cColX[cGroupFrom[i]] - 6;
    lRight := cColX[cGroupTo[i]] + cKnob + 6;
    lWidth := lRight - lLeft;
    if lWidth < Length(cGroupText[i]) * 7 + 8 then
      lWidth := Length(cGroupText[i]) * 7 + 8;
    AddLabel((lLeft + lRight) div 2 - lWidth div 2, 4, lWidth, cGroupText[i], True, taCenter);
  end;
  for i := 0 to cCols - 1 do
    AddLabel(cColX[i] - 8, 20, cKnob + 16, cColHead[i], False, taCenter, 7);

  for lPart := 1 to MC303_PARTS do
  begin
    lY := cRowTop + (lPart - 1) * cRowHeight;
    AddLabel(10, lY + 3, 26, IntToStr(lPart), True, taRightJustify);

    FSwitches[mpRxNoteMessage, lPart] := TLedSwitch.Create(Self);
    with FSwitches[mpRxNoteMessage, lPart] do
    begin
      Parent := FBuildParent;
      SetBounds(50, lY + 6, 16, 11);
      SetCheckedSilent(Mc303Params[mpRxNoteMessage].Default <> 0);
      Tag := Ord(mpRxNoteMessage) * cTagPartBits + lPart;
      OnChange := @SwitchChange;
    end;

    for i := 0 to cCols - 1 do
      CreateKnob(cColId[i], lPart, cColX[i], lY, cKnob, cKnob, ksDial, []);
  end;
end;

{ ---- veranderingen ---- }

procedure TMc303Frame.Changed(AId: TMc303ParamId; APart, AValue: Integer);
var
  lName: string;
begin
  if Assigned(FValues[AId, APart]) then
    FValues[AId, APart].Value := AValue;
  lName := Mc303Params[AId].Name;
  if APart > 0 then
    lName := lName + '  (part ' + IntToStr(APart) + ')';
  FValueName.Caption := lName;
  FValueDisplay.Value := AValue;
  if Assigned(FOnParamChange) then
    FOnParamChange(Self, AId, APart, AValue);
end;

procedure TMc303Frame.KnobChange(Sender: TObject);
var
  lTag: Integer;
begin
  lTag := (Sender as TKnob).Tag;
  Changed(TMc303ParamId(lTag div cTagPartBits), lTag mod cTagPartBits, (Sender as TKnob).Value);
end;

procedure TMc303Frame.SwitchChange(Sender: TObject);
var
  lTag: Integer;
begin
  lTag := (Sender as TLedSwitch).Tag;
  Changed(TMc303ParamId(lTag div cTagPartBits), lTag mod cTagPartBits,
    Ord((Sender as TLedSwitch).Checked));
end;

procedure TMc303Frame.SetParam(AId: TMc303ParamId; APart, AValue: Integer);
begin
  if (APart < 0) or (APart > MC303_PARTS) then Exit;
  if Assigned(FSwitches[AId, APart]) then
    FSwitches[AId, APart].SetCheckedSilent(AValue <> 0)
  else if Assigned(FKnobs[AId, APart]) then
  begin
    FKnobs[AId, APart].SetValueSilent(AValue);
    if Assigned(FValues[AId, APart]) then
      FValues[AId, APart].Value := FKnobs[AId, APart].Value;
  end;
end;

end.
