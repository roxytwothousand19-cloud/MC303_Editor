unit uMc303PageLfo;

{$mode objfpc}{$H+}

{ De pagina "LFO/ADSR": twee parts tegelijk (de keuzeknop linksboven kiest 1-2, 3-4, ... 15-16). Per
  part de LFO-golfvorm, een bron (mod, bend, CAf, PAf, CC1 of CC2) met pitch, TVF cutoff en amplitude en
  twee LFO's (rate, pitch depth, TVF depth, TVA depth), en attack, decay en release met een tekening
  van de omhullende. De knoppen schakelen mee met de gekozen bron en part; wat daarbij bekend is staat
  meteen goed, de rest wordt bij de MC-303 opgevraagd.

  De MC-303 heeft geen sustain, dus de tekening is een schets met een vast plateau (zie
  uEnvelopeView). Attack, decay en release zijn dezelfde parameters als op de mixerpagina. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, uKnob, uKnobPaint, uEnvelopeView, uMc303Sysex,
  uMc303Registry, uMc303Page;

type
  TLfoPanel = record
    Part: Integer;
    PartLabel: TLabel;
    Wave: Integer;                              // plek van de golfvorm in het register
    Source: TKnob;                              // welke bron de knoppen nu tonen
    Ctl: array[TMc303Ctl] of Integer;           // plekken in het register
    Adsr: array[0..2] of Integer;               // attack, decay, release
    Env: TEnvelopeView;
  end;

  TLfoPage = class(TMc303Page)
  private
    FPairKnob: TKnob;
    FLfo: array[0..1] of TLfoPanel;
    procedure BuildPanel(APanel, ATop: Integer);
    procedure RebindPanel(APanel: Integer);
    procedure NeedPanel(APanel: Integer);
    procedure PairChange(Sender: TObject);
    procedure SourceChange(Sender: TObject);
    procedure UpdateEnvelopes;
  protected
    procedure Build; override;
  public
    procedure RequestData; override;
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); override;
  end;

implementation

{$R *.lfm}

const
  cAdsrId: array[0..2] of TMc303ParamId = (mpToneAttack, mpToneDecay, mpToneRelease);

procedure TLfoPage.Build;
const
  cPanelTop: array[0..1] of Integer = (78, 236);
var
  i: Integer;
begin
  Registry.AddLabel(16, 0, 230, 'parts (MIDI channels)', True, taCenter);
  FPairKnob := TKnob.Create(Self);
  FPairKnob.Parent := Self;
  FPairKnob.SetBounds(16, 14, 230, 62);
  FPairKnob.Style := ksSelector;
  FPairKnob.SetRange(0, 7, 0);
  FPairKnob.SetValueSilent(0);
  for i := 0 to 7 do
    FPairKnob.Labels.Add(IntToStr(2 * i + 1) + ' - ' + IntToStr(2 * i + 2));
  FPairKnob.OnChange := @PairChange;

  for i := 0 to 1 do
    BuildPanel(i, cPanelTop[i]);
  UpdateEnvelopes;
end;

procedure TLfoPage.BuildPanel(APanel, ATop: Integer);
const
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
  with Registry do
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
      Parent := Self;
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
  end;
  FLfo[APanel].Env := TEnvelopeView.Create(Self);
  FLfo[APanel].Env.Parent := Self;
  FLfo[APanel].Env.SetBounds(690, ATop + 82, 190, 66);
end;

procedure TLfoPage.UpdateEnvelopes;
var
  i: Integer;
begin
  for i := 0 to High(FLfo) do
    if FLfo[i].Env <> nil then
    begin
      FLfo[i].Env.Attack := Registry.CachedValue(mpToneAttack, FLfo[i].Part);
      FLfo[i].Env.Decay := Registry.CachedValue(mpToneDecay, FLfo[i].Part);
      FLfo[i].Env.Release := Registry.CachedValue(mpToneRelease, FLfo[i].Part);
    end;
end;

{ Laat paneel APanel de goede part en bron tonen. }
procedure TLfoPage.RebindPanel(APanel: Integer);
var
  lCtl: TMc303Ctl;
  lSource: TMc303Source;
  i: Integer;
begin
  FLfo[APanel].Part := FPairKnob.Value * 2 + APanel + 1;
  FLfo[APanel].PartLabel.Caption := 'part ' + IntToStr(FLfo[APanel].Part);
  lSource := TMc303Source(FLfo[APanel].Source.Value);
  Registry.Rebind(FLfo[APanel].Wave, mpLfoWaveform, FLfo[APanel].Part);
  for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
    Registry.Rebind(FLfo[APanel].Ctl[lCtl], Mc303CtlParam(lSource, lCtl), FLfo[APanel].Part);
  for i := 0 to 2 do
    Registry.Rebind(FLfo[APanel].Adsr[i], cAdsrId[i], FLfo[APanel].Part);
  UpdateEnvelopes;
end;

{ Vraagt wat paneel APanel nu toont: de golfvorm, de 11 waarden van de gekozen bron en de tone
  modify-reeks (waar attack, decay en release in zitten). }
procedure TLfoPage.NeedPanel(APanel: Integer);
var
  lSource: TMc303Source;
  lPart: Integer;
begin
  lPart := FLfo[APanel].Part;
  lSource := TMc303Source(FLfo[APanel].Source.Value);
  Registry.NeedData(mpLfoWaveform, mpLfoWaveform, lPart);
  Registry.NeedData(Mc303CtlParam(lSource, ctlPitch), Mc303CtlParam(lSource, ctlLfo2Tva), lPart);
  Registry.NeedData(mpToneVibratoRate, mpToneVibratoDelay, lPart);
end;

procedure TLfoPage.RequestData;
var
  i: Integer;
begin
  for i := 0 to High(FLfo) do
    NeedPanel(i);
end;

procedure TLfoPage.PairChange(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(FLfo) do
    RebindPanel(i);
  RequestData;
end;

procedure TLfoPage.SourceChange(Sender: TObject);
var
  lPanel: Integer;
begin
  lPanel := -(Sender as TKnob).Tag - 1;
  RebindPanel(lPanel);
  NeedPanel(lPanel);
end;

procedure TLfoPage.ValuesChanged(AId: TMc303ParamId; APart: Integer);
begin
  if AId in [mpToneAttack, mpToneDecay, mpToneRelease] then
    UpdateEnvelopes;
end;

end.
