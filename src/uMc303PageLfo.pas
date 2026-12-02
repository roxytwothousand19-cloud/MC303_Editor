unit uMc303PageLfo;

{$mode objfpc}{$H+}

{ De pagina "LFO/ADSR": een part tegelijk (de knoppen 1 t/m 16 bovenin kiezen welke). Van die part
  staat alles in beeld:
    - de LFO-golfvorm;
    - een tabel (matrix) met de zes bronnen (mod, bend, CAf, PAf, CC1, CC2) als rijen en per bron de
      elf waarden als kolommen: pitch, TVF cutoff en amplitude, en per LFO de rate, pitch depth, TVF
      depth en TVA depth. Er hoeft niets te wisselen en er is geen verborgen "gekozen bron";
    - attack, decay en release met een tekening van de omhullende.
  Alle knoppen blijven aan hun parameter vast; alleen bij een andere part koppelen ze om (Rebind). Wat
  daarbij bekend is staat meteen goed, de rest wordt bij de MC-303 opgevraagd.

  De MC-303 heeft geen sustain, dus de tekening is een schets met een vast plateau (zie
  uEnvelopeView). Attack, decay en release zijn dezelfde parameters als op de mixerpagina. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, uGlassButton, uKnob, uKnobPaint, uEnvelopeView,
  uMc303Sysex, uMc303Registry, uMc303Page;

type
  TLfoPage = class(TMc303Page)
  private
    FPart: Integer;
    FButtons: array[1..MC303_PARTS] of TGlassButton;
    FWave: Integer;                             // plek van de golfvorm in het register
    FCell: array[TMc303Source, TMc303Ctl] of Integer;
    FAdsr: array[0..2] of Integer;              // attack, decay, release
    FEnv: TEnvelopeView;
    procedure PartClick(Sender: TObject);
    procedure SelectPart(APart: Integer);
    procedure UpdateEnvelope;
  protected
    procedure Build; override;
    function RowOf(const ABind: TBinding): Integer; override;
  public
    procedure RequestData; override;
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); override;
    { De part die nu in beeld is (1..16). }
    property Part: Integer read FPart;
  end;

implementation

{$R *.lfm}


{ Een rij is een bron (mod, bend, CAf, PAf, CC1, CC2): de elf waarden ervan staan naast elkaar. }
function TLfoPage.RowOf(const ABind: TBinding): Integer;
begin
  if (ABind.Id >= mpModPitch) and (ABind.Id <= mpCc2Lfo2Tva) then
    Result := (Ord(ABind.Id) - Ord(mpModPitch)) div 11
  else
    Result := -1;
end;

const
  cAdsrId: array[0..2] of TMc303ParamId = (mpToneAttack, mpToneDecay, mpToneRelease);

procedure TLfoPage.Build;
const
  cAdsrText: array[0..2] of string = ('attack', 'decay', 'release');
  cCtlText: array[TMc303Ctl] of string = (
    'pitch', 'tvf cutoff', 'amplitude', 'rate', 'pitch depth', 'tvf depth', 'tva depth',
    'rate', 'pitch depth', 'tvf depth', 'tva depth');
  cSourceText: array[TMc303Source] of string = ('mod', 'bend', 'CAf', 'PAf', 'CC1', 'CC2');
  cCol0 = 92;                        // de eerste kolom van de tabel en de afstand tussen kolommen
  cColStep = 74;
  cRow0 = 172;                       // de eerste rij van de tabel en de afstand tussen rijen
  cRowStep = 44;
  cCell = 24;
var
  lPart, i, lRow, lCol: Integer;
  lSource: TMc303Source;
  lCtl: TMc303Ctl;
  lButton: TGlassButton;
begin
  FPart := 1;
  with Registry do
  begin
    // de part
    AddLabel(52, 4, 31 * MC303_PARTS, 'part', True, taCenter);
    for lPart := 1 to MC303_PARTS do
    begin
      lButton := TGlassButton.Create(Self);
      lButton.Parent := Self;
      lButton.SetBounds(52 + (lPart - 1) * 32, 22, 30, 30);
      lButton.GroupIndex := 1;
      lButton.AllowAllUp := False;
      lButton.Down := (lPart = 1);
      lButton.Caption := IntToStr(lPart);
      lButton.Tag := lPart;
      lButton.OnClick := @PartClick;
      FButtons[lPart] := lButton;
    end;

    // golfvorm, attack/decay/release en de tekening van de omhullende
    AddLabel(16, 58, 170, 'wave form', True, taCenter);
    FWave := CreateKnob(mpLfoWaveform, FPart, 16, 74, 170, 58, ksSelector,
      ['Sine', 'Random1', 'Random2', 'Square', 'Saw', 'Triangle']).Tag;
    for i := 0 to 2 do
      FAdsr[i] := AddDial(cAdsrId[i], FPart, 430 + i * 66, 86, cAdsrText[i]);
    FEnv := TEnvelopeView.Create(Self);
    FEnv.Parent := Self;
    FEnv.SetBounds(672, 62, 200, 66);

    // de tabel: kolomkoppen
    AddLabel(cCol0 - 6, 136, 3 * cColStep - 20, 'controller', True, taCenter);
    AddLabel(cCol0 + 3 * cColStep - 6, 136, 4 * cColStep - 20, 'LFO 1', True, taCenter);
    AddLabel(cCol0 + 7 * cColStep - 6, 136, 4 * cColStep - 20, 'LFO 2', True, taCenter);
    for lCol := 0 to Ord(High(TMc303Ctl)) do
      AddLabel(cCol0 + lCol * cColStep - 18, 152, cCell + 36, cCtlText[TMc303Ctl(lCol)], False,
        taCenter, 7);

    // de tabel: een rij per bron
    for lSource := Low(TMc303Source) to High(TMc303Source) do
    begin
      lRow := Ord(lSource);
      AddLabel(8, cRow0 + lRow * cRowStep + 6, 60, cSourceText[lSource], True, taLeftJustify);
      for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
        FCell[lSource, lCtl] := AddCell(Mc303CtlParam(lSource, lCtl), FPart,
          cCol0 + Ord(lCtl) * cColStep, cRow0 + lRow * cRowStep, cCell);
    end;
  end;
  UpdateEnvelope;
end;

procedure TLfoPage.UpdateEnvelope;
begin
  if FEnv = nil then Exit;
  FEnv.Attack := Registry.CachedValue(mpToneAttack, FPart);
  FEnv.Decay := Registry.CachedValue(mpToneDecay, FPart);
  FEnv.Release := Registry.CachedValue(mpToneRelease, FPart);
end;

{ Laat alle knoppen de gekozen part tonen. }
procedure TLfoPage.SelectPart(APart: Integer);
var
  lSource: TMc303Source;
  lCtl: TMc303Ctl;
  i: Integer;
begin
  FPart := APart;
  if not FButtons[APart].Down then
    FButtons[APart].Down := True;
  Registry.Rebind(FWave, mpLfoWaveform, FPart);
  for lSource := Low(TMc303Source) to High(TMc303Source) do
    for lCtl := Low(TMc303Ctl) to High(TMc303Ctl) do
      Registry.Rebind(FCell[lSource, lCtl], Mc303CtlParam(lSource, lCtl), FPart);
  for i := 0 to 2 do
    Registry.Rebind(FAdsr[i], cAdsrId[i], FPart);
  UpdateEnvelope;
end;

procedure TLfoPage.PartClick(Sender: TObject);
begin
  SelectPart((Sender as TGlassButton).Tag);
  RequestData;
end;

{ Vraagt wat de pagina toont: de golfvorm, per bron de 11 waarden (een opvraging per bron) en de tone
  modify-reeks (waar attack, decay en release in zitten). }
procedure TLfoPage.RequestData;
var
  lSource: TMc303Source;
begin
  Registry.NeedData(mpLfoWaveform, mpLfoWaveform, FPart);
  for lSource := Low(TMc303Source) to High(TMc303Source) do
    Registry.NeedData(Mc303CtlParam(lSource, ctlPitch), Mc303CtlParam(lSource, ctlLfo2Tva), FPart);
  Registry.NeedData(mpToneVibratoRate, mpToneVibratoDelay, FPart);
end;

procedure TLfoPage.ValuesChanged(AId: TMc303ParamId; APart: Integer);
begin
  if AId in [mpToneAttack, mpToneDecay, mpToneRelease] then
    UpdateEnvelope;
end;

end.
