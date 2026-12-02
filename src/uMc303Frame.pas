unit uMc303Frame;

{$mode objfpc}{$H+}

{ Het scherm van de MC-303-editor als frame, zodat dezelfde editor standalone in een eigen venster
  kan staan en als paneel in de VSR-880. Het frame opent zelf geen MIDI-poorten: wie het host
  luistert naar OnParamChange en stuurt het bericht, antwoordt op OnNeedData met een opvraging, en
  meldt waarden van de MC-303 terug met SetParam.

  Bovenin staan de titel, een display met de laatst gewijzigde waarde en de keuzeknop voor de
  pagina. De pagina's:
    sys-effects     delay/reverb en flanger/chorus (systeemparameters);
    mixer setup 1   per part (1..16): aan/uit, level, pan, cutoff, resonance, attack, decay,
                    release, vibrato rate/depth/delay en de sends naar chorus en reverb;
    LFO/ADSR        twee parts tegelijk: golfvorm, een bron (mod, bend, CAf, PAf, CC1, CC2) met
                    pitch, cutoff, amplitude en twee LFO's, en attack, decay en release.
  De bereiken komen uit uMc303Sysex. De rest komt stap voor stap erbij.

  De delen heten hier 1..16 en zijn de MIDI-kanalen van de sound module-modus.

  Intern staat elke knop, schakelaar of display in een register (FBind): welke parameter en welk
  deel hij nu toont. Dezelfde parameter kan op meer plaatsen staan (attack staat op de mixerpagina
  en op de LFO-pagina); een verandering gaat naar al die plaatsen. De knoppen op de LFO-pagina
  wisselen van bron en van deel (opnieuw koppelen). Van elke waarde die we kennen staat een kopie
  in FCache, zodat een knop na het koppelen meteen goed staat.

  De getallen op de displays zijn de ruwe waarden van de MC-303 (0..127), nog niet omgerekend naar
  cent, Hz of procenten: die omrekening moet nog op de echte MC-303 worden gemeten. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, uKnob, uKnobPaint,
  uSegDisplay, uLedSwitch, uEnvelopeView, uMc303Sysex;

type
  { Een knop of schakelaar is veranderd: AId is de parameter, APart het deel (0 = een
    systeemparameter), AValue de nieuwe waarde. }
  TMc303ParamEvent = procedure(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer) of object;

  { Het frame wil de waarden van de parameters AFirst..ALast van deel APart van de MC-303 weten
    (ze liggen naast elkaar, dus een opvraging volstaat). }
  TMc303NeedEvent = procedure(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer) of object;

  TBinding = record
    Id: TMc303ParamId;
    Part: Integer;
    Knob: TKnob;
    Switch: TLedSwitch;
    Display: TSegDisplay;
  end;

  TLfoPanel = record
    Part: Integer;
    PartLabel: TLabel;
    Wave: Integer;                              // plek van de golfvorm in FBind
    Source: TKnob;                              // welke bron de knoppen nu tonen
    Ctl: array[TMc303Ctl] of Integer;           // plekken in FBind
    Adsr: array[0..2] of Integer;               // attack, decay, release
    Env: TEnvelopeView;
  end;

  TMc303Frame = class(TFrame)
    lblTitle: TLabel;
  private
    FBind: array of TBinding;
    FCache: array[TMc303ParamId, 0..MC303_PARTS] of Integer;
    FKnown: array[TMc303ParamId, 0..MC303_PARTS] of Boolean;
    FHeader: TPanel;
    FPages: array[0..3] of TPanel;
    FPageKnob: TKnob;
    FPairKnob: TKnob;
    FLfo: array[0..1] of TLfoPanel;
    FValueName: TLabel;
    FValueDisplay: TSegDisplay;
    FBuildParent: TWinControl;
    FOnParamChange: TMc303ParamEvent;
    FOnNeedData: TMc303NeedEvent;
    function NewBinding(AId: TMc303ParamId; APart: Integer; AKnob: TKnob; ASwitch: TLedSwitch;
      ADisplay: TSegDisplay): Integer;
    function CreateKnob(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight: Integer;
      AStyle: TKnobStyle; const ALabels: array of string): TKnob;
    function AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
      const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
    function AddDial(AId: TMc303ParamId; APart, ALeft, ATop: Integer;
      const ACaption: string): Integer;
    function AddLabel(ALeft, ATop, AWidth: Integer; const ACaption: string; ABold: Boolean = True;
      AAlignment: TAlignment = taCenter; ASize: Integer = 0): TLabel;
    function NewPage: TPanel;
    function CachedValue(AId: TMc303ParamId; APart: Integer): Integer;
    procedure ShowOn(AIndex, AValue: Integer);
    procedure Rebind(AIndex: Integer; AId: TMc303ParamId; APart: Integer);
    procedure UpdateEnvelopes;
    procedure ApplyValue(AIndex, AValue: Integer);
    procedure KnobChange(Sender: TObject);
    procedure SwitchChange(Sender: TObject);
    procedure PageChange(Sender: TObject);
    procedure PairChange(Sender: TObject);
    procedure SourceChange(Sender: TObject);
    procedure RebindPanel(APanel: Integer);
    procedure NeedPanel(APanel: Integer);
    procedure NeedData(AFirst, ALast: TMc303ParamId; APart: Integer);
    procedure BuildHeader;
    procedure BuildEffectsPage;
    procedure BuildReverbSection;
    procedure BuildChorusSection;
    procedure BuildMixerPage;
    procedure BuildMixer2Page;
    procedure BuildLfoPage;
    procedure BuildLfoPanel(APanel, ATop: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    { Zet een waarde die van de MC-303 komt, zonder OnParamChange (anders stuurt de editor hem
      terug). APart is 0 voor een systeemparameter, anders 1..16. }
    procedure SetParam(AId: TMc303ParamId; APart, AValue: Integer);
    { Vraagt (via OnNeedData) de waarden die nu in beeld zijn en die niet bij het verbinden al
      zijn opgevraagd. Roep dit aan nadat er verbonden is. }
    procedure RequestVisible;
    property OnParamChange: TMc303ParamEvent read FOnParamChange write FOnParamChange;
    property OnNeedData: TMc303NeedEvent read FOnNeedData write FOnNeedData;
  end;

implementation

{$R *.lfm}

const
  cPanelGrey = $A4A0A0;              // het grijs van het oude programma (BGR)
  cPageMixer2 = 2;
  cPageLfo = 3;

constructor TMc303Frame.Create(AOwner: TComponent);
var
  lId: TMc303ParamId;
  lPart: Integer;
begin
  inherited Create(AOwner);
  Color := cPanelGrey;
  ShowHint := True;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    for lPart := 0 to MC303_PARTS do
      FCache[lId, lPart] := Mc303Params[lId].Default;
  BuildHeader;
  BuildEffectsPage;
  BuildMixerPage;
  BuildMixer2Page;
  BuildLfoPage;
  PageChange(nil);
end;

{ ---- bouwstenen ---- }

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

function TMc303Frame.NewBinding(AId: TMc303ParamId; APart: Integer; AKnob: TKnob;
  ASwitch: TLedSwitch; ADisplay: TSegDisplay): Integer;
begin
  Result := Length(FBind);
  SetLength(FBind, Result + 1);
  FBind[Result].Id := AId;
  FBind[Result].Part := APart;
  FBind[Result].Knob := AKnob;
  FBind[Result].Switch := ASwitch;
  FBind[Result].Display := ADisplay;
  if AKnob <> nil then AKnob.Tag := Result;
  if ASwitch <> nil then ASwitch.Tag := Result;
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
  Result.Hint := Mc303Params[AId].Name;
  Result.SetValueSilent(CachedValue(AId, APart));
  NewBinding(AId, APart, Result, nil, nil);
  Result.OnChange := @KnobChange;
end;

function TMc303Frame.AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
  const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
var
  lDisplay: TSegDisplay;
begin
  Result := CreateKnob(AId, 0, ALeft, ATop, AWidth, AHeight, AStyle, ALabels);
  AddLabel(ALeft, ATop - 18, AWidth, ACaption);
  if AStyle = ksDial then
  begin
    // de waarde op een LED-display onder de knop (drie cijfers, zoals de 0-127 van de MC-303)
    lDisplay := TSegDisplay.Create(Self);
    lDisplay.Parent := FBuildParent;
    lDisplay.Digits := 3;
    lDisplay.Left := ALeft + (AWidth - lDisplay.Width) div 2;
    lDisplay.Top := ATop + AHeight + 4;
    lDisplay.Value := Result.Value;
    FBind[Result.Tag].Display := lDisplay;
  end;
end;

{ Een kleine knop met een kopje erboven en een display eronder. Geeft de plek in FBind. }
function TMc303Frame.AddDial(AId: TMc303ParamId; APart, ALeft, ATop: Integer;
  const ACaption: string): Integer;
const
  cDial = 30;
  cCell = 64;
var
  lKnob: TKnob;
  lDisplay: TSegDisplay;
begin
  AddLabel(ALeft - (cCell - cDial) div 2, ATop - 18, cCell, ACaption, True, taCenter, 8);
  lKnob := CreateKnob(AId, APart, ALeft, ATop, cDial, cDial, ksDial, []);
  Result := lKnob.Tag;
  lDisplay := TSegDisplay.Create(Self);
  lDisplay.Parent := FBuildParent;
  lDisplay.Digits := 3;
  lDisplay.SetBounds(ALeft + (cDial - lDisplay.Width) div 2, ATop + cDial + 3, lDisplay.Width, 16);
  lDisplay.Value := lKnob.Value;
  FBind[Result].Display := lDisplay;
end;

{ ---- koppen en waarden ---- }

function TMc303Frame.CachedValue(AId: TMc303ParamId; APart: Integer): Integer;
begin
  Result := FCache[AId, APart];                 // staat standaard op de standaardwaarde
end;

{ Laat AValue zien op alles wat bij binding AIndex hoort, zonder dat het een verandering
  door de gebruiker lijkt. }
procedure TMc303Frame.ShowOn(AIndex, AValue: Integer);
begin
  with FBind[AIndex] do
  begin
    if Switch <> nil then
      Switch.SetCheckedSilent(AValue <> 0);
    if Knob <> nil then
    begin
      Knob.SetValueSilent(AValue);
      if Display <> nil then
        Display.Value := Knob.Value;
    end;
  end;
end;

{ Laat binding AIndex een andere parameter of een ander deel tonen: bereik, hint en waarde. }
procedure TMc303Frame.Rebind(AIndex: Integer; AId: TMc303ParamId; APart: Integer);
begin
  FBind[AIndex].Id := AId;
  FBind[AIndex].Part := APart;
  if FBind[AIndex].Knob <> nil then
  begin
    with Mc303Params[AId] do
      FBind[AIndex].Knob.SetRange(Min, Max, Default);
    FBind[AIndex].Knob.Hint := Mc303Params[AId].Name;
  end;
  ShowOn(AIndex, CachedValue(AId, APart));
end;

procedure TMc303Frame.UpdateEnvelopes;
var
  i: Integer;
begin
  for i := 0 to High(FLfo) do
    if FLfo[i].Env <> nil then
    begin
      FLfo[i].Env.Attack := CachedValue(mpToneAttack, FLfo[i].Part);
      FLfo[i].Env.Decay := CachedValue(mpToneDecay, FLfo[i].Part);
      FLfo[i].Env.Release := CachedValue(mpToneRelease, FLfo[i].Part);
    end;
end;

procedure TMc303Frame.SetParam(AId: TMc303ParamId; APart, AValue: Integer);
var
  i: Integer;
begin
  if (APart < 0) or (APart > MC303_PARTS) then Exit;
  FCache[AId, APart] := AValue;
  FKnown[AId, APart] := True;
  for i := 0 to High(FBind) do
    if (FBind[i].Id = AId) and (FBind[i].Part = APart) then
      ShowOn(i, AValue);
  UpdateEnvelopes;
end;

{ De gebruiker heeft binding AIndex veranderd. }
procedure TMc303Frame.ApplyValue(AIndex, AValue: Integer);
var
  i: Integer;
  lId: TMc303ParamId;
  lPart: Integer;
  lName: string;
begin
  lId := FBind[AIndex].Id;
  lPart := FBind[AIndex].Part;
  FCache[lId, lPart] := AValue;
  FKnown[lId, lPart] := True;
  // dezelfde parameter op een andere plek (attack op de mixer- en op de LFO-pagina)
  for i := 0 to High(FBind) do
    if (i <> AIndex) and (FBind[i].Id = lId) and (FBind[i].Part = lPart) then
      ShowOn(i, AValue);
  if FBind[AIndex].Display <> nil then
    FBind[AIndex].Display.Value := AValue;
  UpdateEnvelopes;

  lName := Mc303Params[lId].Name;
  if lPart > 0 then
    lName := lName + '  (part ' + IntToStr(lPart) + ')';
  FValueName.Caption := lName;
  FValueDisplay.Value := AValue;
  if Assigned(FOnParamChange) then
    FOnParamChange(Self, lId, lPart, AValue);
end;

procedure TMc303Frame.KnobChange(Sender: TObject);
begin
  ApplyValue((Sender as TKnob).Tag, (Sender as TKnob).Value);
end;

procedure TMc303Frame.SwitchChange(Sender: TObject);
begin
  ApplyValue((Sender as TLedSwitch).Tag, Ord((Sender as TLedSwitch).Checked));
end;

procedure TMc303Frame.NeedData(AFirst, ALast: TMc303ParamId; APart: Integer);
begin
  if Assigned(FOnNeedData) then
    FOnNeedData(Self, AFirst, ALast, APart);
end;

{ ---- de kop en de pagina's ---- }

procedure TMc303Frame.BuildHeader;
begin
  FHeader := TPanel.Create(Self);
  FHeader.Parent := Self;
  FHeader.Align := alTop;
  FHeader.Height := 84;
  FHeader.BevelOuter := bvNone;
  FHeader.ParentColor := False;
  FHeader.Color := cPanelGrey;
  FBuildParent := FHeader;

  lblTitle.Parent := FHeader;
  lblTitle.Font.Color := clWhite;
  lblTitle.SetBounds(16, 32, 200, 16);

  AddLabel(300, 12, 60, 'value', True, taLeftJustify);
  FValueName := AddLabel(350, 12, 300, '', False, taLeftJustify);
  FValueDisplay := TSegDisplay.Create(Self);
  FValueDisplay.Parent := FHeader;
  FValueDisplay.Digits := 3;
  FValueDisplay.SetBounds(300, 36, 70, 30);

  // de keuzeknop voor de pagina, rechtsboven zoals in het oude programma
  FPageKnob := TKnob.Create(Self);
  FPageKnob.Parent := FHeader;
  FPageKnob.SetBounds(620, 2, 270, 80);
  FPageKnob.Style := ksSelector;
  FPageKnob.SetRange(0, 3, 0);
  FPageKnob.SetValueSilent(0);                 // SetRange houdt de oude waarde aan: begin vooraan
  FPageKnob.Labels.Add('sys-effects');
  FPageKnob.Labels.Add('mixer setup 1');
  FPageKnob.Labels.Add('mixer setup 2');
  FPageKnob.Labels.Add('LFO/ADSR');
  FPageKnob.OnChange := @PageChange;
end;

procedure TMc303Frame.PageChange(Sender: TObject);
var
  i: Integer;
begin
  for i := Low(FPages) to High(FPages) do
    FPages[i].Visible := (i = FPageKnob.Value);
  if Sender <> nil then
    RequestVisible;
end;

procedure TMc303Frame.RequestVisible;
var
  i: Integer;
begin
  if FPageKnob.Value = cPageLfo then
    for i := 0 to High(FLfo) do
      NeedPanel(i)
  else if FPageKnob.Value = cPageMixer2 then
    // alle part-instellingen van 1x 03 t/m 1x 23 in een opvraging per part
    for i := 1 to MC303_PARTS do
      NeedData(mpRxPitchBend, mpRxBankSelect, i);
end;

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
  lSwitch: TLedSwitch;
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

    lSwitch := TLedSwitch.Create(Self);
    lSwitch.Parent := FBuildParent;
    lSwitch.SetBounds(50, lY + 6, 16, 11);
    lSwitch.Hint := Mc303Params[mpRxNoteMessage].Name;
    lSwitch.SetCheckedSilent(CachedValue(mpRxNoteMessage, lPart) <> 0);
    NewBinding(mpRxNoteMessage, lPart, nil, lSwitch, nil);
    lSwitch.OnChange := @SwitchChange;

    for i := 0 to cCols - 1 do
      CreateKnob(cColId[i], lPart, cColX[i], lY, cKnob, cKnob, ksDial, []);
  end;
end;

{ ---- mixer setup 2 ---- }

procedure TMc303Frame.BuildMixer2Page;
const
  cRowTop = 40;
  cRowHeight = 23;                   // 16 rijen en drie regels legenda moeten onder elkaar passen
  cKnob = 22;
  cCols = 10;
  cColId: array[0..cCols - 1] of TMc303ParamId = (
    mpVelocitySenseDepth, mpVelocitySenseOffset, mpKeyRangeLow, mpKeyRangeHigh, mpCc1Number,
    mpCc2Number, mpPitchKeyShift, mpPitchOffsetFine, mpUseForRhythm, mpAssignMode);
  cColX: array[0..cCols - 1] of Integer = (60, 96, 148, 184, 236, 272, 324, 360, 410, 462);
  cColHead: array[0..cCols - 1] of string = (
    'depth', 'offset', 'low', 'high', 'CC1', 'CC2', 'shift', 'fine', 'use', 'mode');
  cGroups = 6;
  cGroupFrom: array[0..cGroups - 1] of Integer = (0, 2, 4, 6, 8, 9);
  cGroupTo: array[0..cGroups - 1] of Integer = (1, 3, 5, 7, 8, 9);
  cGroupText: array[0..cGroups - 1] of string = (
    'velocity sense', 'key range', 'controller no.', 'pitch', 'rhythm', 'assign');
  cSwitches = 17;
  cSwitchLeft = 500;
  cSwitchStep = 22;
  cSwitchId: array[0..cSwitches - 1] of TMc303ParamId = (
    mpRxPitchBend, mpRxChPressure, mpRxProgramChange, mpRxControlChange, mpRxPolyPressure,
    mpRxNoteMessage, mpRxRpn, mpRxNrpn, mpRxModulation, mpRxVolume, mpRxPanpot, mpRxExpression,
    mpRxHold1, mpRxPortamento, mpRxSostenuto, mpRxSoft, mpMonoPoly);
var
  lPart, i, lY, lLeft, lRight, lWidth: Integer;
  lKnob: TKnob;
  lSwitch: TLedSwitch;
begin
  FPages[cPageMixer2] := NewPage;

  AddLabel(0, 4, 42, 'part', True, taCenter);
  for i := 0 to cGroups - 1 do
  begin
    lLeft := cColX[cGroupFrom[i]] - 6;
    lRight := cColX[cGroupTo[i]] + cKnob + 6;
    lWidth := lRight - lLeft;
    if lWidth < Length(cGroupText[i]) * 7 + 8 then
      lWidth := Length(cGroupText[i]) * 7 + 8;
    AddLabel((lLeft + lRight) div 2 - lWidth div 2, 4, lWidth, cGroupText[i], True, taCenter);
  end;
  for i := 0 to cCols - 1 do
    AddLabel(cColX[i] - 8, 20, cKnob + 16, cColHead[i], False, taCenter, 7);
  AddLabel(cSwitchLeft, 4, cSwitches * cSwitchStep, 'switches (on / off)', True, taCenter);
  for i := 0 to cSwitches - 1 do
    AddLabel(cSwitchLeft + i * cSwitchStep - 3, 20, 22, Chr(Ord('A') + i), False, taCenter, 7);

  for lPart := 1 to MC303_PARTS do
  begin
    lY := cRowTop + (lPart - 1) * cRowHeight;
    AddLabel(10, lY + 3, 26, IntToStr(lPart), True, taRightJustify);
    for i := 0 to cCols - 1 do
    begin
      lKnob := CreateKnob(cColId[i], lPart, cColX[i], lY, cKnob, cKnob, ksDial, []);
      // rhythm use (off, map 1, map 2) and assign mode (single, limited-multi, full-multi) have
      // three positions: one tick per position
      if cColId[i] in [mpUseForRhythm, mpAssignMode] then
        lKnob.TickCount := 3;
    end;
    for i := 0 to cSwitches - 1 do
    begin
      lSwitch := TLedSwitch.Create(Self);
      lSwitch.Parent := FBuildParent;
      lSwitch.SetBounds(cSwitchLeft + i * cSwitchStep - 1, lY + 6, 16, 11);
      lSwitch.Hint := Mc303Params[cSwitchId[i]].Name;
      lSwitch.SetCheckedSilent(CachedValue(cSwitchId[i], lPart) <> 0);
      NewBinding(cSwitchId[i], lPart, nil, lSwitch, nil);
      lSwitch.OnChange := @SwitchChange;
    end;
  end;

  lY := cRowTop + MC303_PARTS * cRowHeight + 4;
  AddLabel(60, lY, 820,
    'A: pitch bend | B: CAf | C: program change | D: control change | E: PAf | F: note message | ' +
    'G: RPN | H: NRPN | I: modulation', False, taLeftJustify, 8);
  AddLabel(60, lY + 15, 820,
    'J: volume | K: panpot | L: expression | M: hold 1 | N: portamento | O: sostenuto | P: soft | ' +
    'Q: poly (on) or mono (off)', False, taLeftJustify, 8);
  AddLabel(60, lY + 30, 820,
    'rhythm use: off, map 1, map 2   |   assign mode: single, limited-multi, full-multi',
    False, taLeftJustify, 8);
end;

{ ---- de LFO/ADSR-pagina ---- }

procedure TMc303Frame.BuildLfoPage;
const
  cPanelTop: array[0..1] of Integer = (78, 236);
var
  i: Integer;
begin
  FPages[cPageLfo] := NewPage;

  AddLabel(16, 0, 230, 'parts (MIDI channels)', True, taCenter);
  FPairKnob := TKnob.Create(Self);
  FPairKnob.Parent := FBuildParent;
  FPairKnob.SetBounds(16, 14, 230, 62);
  FPairKnob.Style := ksSelector;
  FPairKnob.SetRange(0, 7, 0);
  FPairKnob.SetValueSilent(0);
  for i := 0 to 7 do
    FPairKnob.Labels.Add(IntToStr(2 * i + 1) + ' - ' + IntToStr(2 * i + 2));
  FPairKnob.OnChange := @PairChange;

  for i := 0 to 1 do
    BuildLfoPanel(i, cPanelTop[i]);
  UpdateEnvelopes;
end;

procedure TMc303Frame.BuildLfoPanel(APanel, ATop: Integer);
const
  cAdsrId: array[0..2] of TMc303ParamId = (mpToneAttack, mpToneDecay, mpToneRelease);
  cAdsrText: array[0..2] of string = ('attack', 'decay', 'release');
  cCtlText: array[TMc303Ctl] of string = (
    'pitch', 'tvf cutoff', 'amplitude', 'rate', 'pitch depth', 'tvf depth', 'tva depth',
    'rate', 'pitch depth', 'tvf depth', 'tva depth');
  cCtlX: array[TMc303Ctl] of Integer = (
    440, 510, 580, 64, 130, 196, 262, 400, 466, 532, 598);
  cRowA = 22;                        // bovenkant van de knoppen in de eerste rij
  cRowB = 104;                       // en in de tweede
var
  lCtl: TMc303Ctl;
  i, lY: Integer;
begin
  FLfo[APanel].Part := APanel + 1;
  FLfo[APanel].PartLabel := AddLabel(8, ATop + 2, 60, 'part ' + IntToStr(APanel + 1), True,
    taLeftJustify);

  // golfvorm en bron
  AddLabel(64, ATop + 2, 170, 'wave form', True, taCenter);
  FLfo[APanel].Wave := CreateKnob(mpLfoWaveform, APanel + 1, 64, ATop + 16, 170, 62, ksSelector,
    ['Sine', 'Random1', 'Random2', 'Square', 'Saw', 'Triangle']).Tag;
  AddLabel(240, ATop + 2, 180, 'mod', True, taCenter);
  FLfo[APanel].Source := TKnob.Create(Self);
  with FLfo[APanel].Source do
  begin
    Parent := FBuildParent;
    SetBounds(240, ATop + 16, 180, 62);
    Style := ksSelector;
    SetRange(0, 5, 0);
    SetValueSilent(0);
    Labels.Add('mod');
    Labels.Add('bend');
    Labels.Add('CAf');
    Labels.Add('PAf');
    Labels.Add('CC1');
    Labels.Add('CC2');
    Tag := -(APanel + 1);
    OnChange := @SourceChange;
  end;

  // pitch, cutoff en amplitude van de gekozen bron, daarna de twee LFO's
  for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
  begin
    if lCtl <= ctlAmp then lY := cRowA else lY := cRowB;
    FLfo[APanel].Ctl[lCtl] := AddDial(Mc303CtlParam(srcMod, lCtl), APanel + 1, cCtlX[lCtl],
      ATop + lY, cCtlText[lCtl]);
  end;
  AddLabel(8, ATop + cRowB + 8, 52, 'LFO 1', True, taLeftJustify);
  AddLabel(342, ATop + cRowB + 8, 52, 'LFO 2', True, taLeftJustify);

  // attack, decay en release (de MC-303 heeft geen sustain) met de tekening ervan
  for i := 0 to 2 do
    FLfo[APanel].Adsr[i] := AddDial(cAdsrId[i], APanel + 1, 700 + i * 62, ATop + cRowA,
      cAdsrText[i]);
  FLfo[APanel].Env := TEnvelopeView.Create(Self);
  FLfo[APanel].Env.Parent := FBuildParent;
  FLfo[APanel].Env.SetBounds(690, ATop + 82, 190, 66);
end;

{ Laat beide panelen de goede delen en bron tonen. }
procedure TMc303Frame.RebindPanel(APanel: Integer);
var
  lCtl: TMc303Ctl;
  lSource: TMc303Source;
  i: Integer;
const
  cAdsrId: array[0..2] of TMc303ParamId = (mpToneAttack, mpToneDecay, mpToneRelease);
begin
  FLfo[APanel].Part := FPairKnob.Value * 2 + APanel + 1;
  FLfo[APanel].PartLabel.Caption := 'part ' + IntToStr(FLfo[APanel].Part);
  lSource := TMc303Source(FLfo[APanel].Source.Value);
  Rebind(FLfo[APanel].Wave, mpLfoWaveform, FLfo[APanel].Part);
  for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
    Rebind(FLfo[APanel].Ctl[lCtl], Mc303CtlParam(lSource, lCtl), FLfo[APanel].Part);
  for i := 0 to 2 do
    Rebind(FLfo[APanel].Adsr[i], cAdsrId[i], FLfo[APanel].Part);
  UpdateEnvelopes;
end;

{ Vraagt wat paneel APanel nu toont: de golfvorm, de 11 waarden van de gekozen bron en de tone
  modify-reeks (waar attack, decay en release in zitten). }
procedure TMc303Frame.NeedPanel(APanel: Integer);
var
  lSource: TMc303Source;
  lPart: Integer;
begin
  lPart := FLfo[APanel].Part;
  lSource := TMc303Source(FLfo[APanel].Source.Value);
  NeedData(mpLfoWaveform, mpLfoWaveform, lPart);
  NeedData(Mc303CtlParam(lSource, ctlPitch), Mc303CtlParam(lSource, ctlLfo2Tva), lPart);
  NeedData(mpToneVibratoRate, mpToneVibratoDelay, lPart);
end;

procedure TMc303Frame.PairChange(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(FLfo) do
    RebindPanel(i);
  RequestVisible;
end;

procedure TMc303Frame.SourceChange(Sender: TObject);
var
  lPanel: Integer;
begin
  lPanel := -(Sender as TKnob).Tag - 1;
  RebindPanel(lPanel);
  NeedPanel(lPanel);
end;

end.
