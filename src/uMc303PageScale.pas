unit uMc303PageScale;

{$mode objfpc}{$H+}

{ De pagina "scale tuning": van een part (de knoppen 1 t/m 16 bovenin kiezen welke) kun je elk van de
  twaalf noten (C t/m B) fijn stemmen, -64 tot +63 cent. De stemming geldt voor die noot in alle
  octaven. 0 cent is gelijkzwevend (de standaard van de MC-303). Onderaan staan drie voorbeelden uit
  de handleiding (blz. 114): gelijkzwevend, zuiver (met C als grondtoon) en Arabisch.

  Net als op de LFO-pagina staat er een part tegelijk in beeld en koppelen de knoppen om (Rebind) bij een
  andere part. Onder elke knop staat de stemming in cent; het display toont de ruwe waarde (40H = 0). }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, uGlassButton, uKnob, uKnobPaint,
  uMc303Sysex, uMc303Registry, uMc303Page;

type
  TScalePage = class(TMc303Page)
  private
    FPart: Integer;
    FButtons: array[1..MC303_PARTS] of TGlassButton;
    FCell: array[0..11] of Integer;             // plek van de knoppen in het register
    FCents: array[0..11] of TLabel;
    procedure PartClick(Sender: TObject);
    procedure PresetClick(Sender: TObject);
    procedure SelectPart(APart: Integer);
    procedure UpdateTexts;
  protected
    procedure Build; override;
  public
    procedure RequestData; override;
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); override;
    { De part die nu in beeld is (1..16). }
    property Part: Integer read FPart;
  end;

const
  { De voorbeeldstemmingen in cent per noot (C t/m B), uit de handleiding (blz. 114). }
  Mc303ScalePresets: array[0..2, 0..11] of Integer = (
    (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
    (0, -8, 4, 16, -14, -2, -10, 2, 14, -16, 14, -12),
    (-6, 45, -2, -12, -51, -8, 43, -4, 47, 0, -10, -49));

implementation

{$R *.lfm}

const
  cNoteName: array[0..11] of string = ('C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B');
  cPresetName: array[0..2] of string = ('equal', 'just (C)', 'arabian');
  cLeft = 48;
  cStep = 68;
  cKnob = 40;

procedure TScalePage.Build;
var
  lPart, i, lX: Integer;
  lButton: TGlassButton;
begin
  FPart := 1;
  with Registry do
  begin
    AddTitle(52, 4, 31 * MC303_PARTS, 'part');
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

    AddTitle(cLeft, 92, 12 * cStep - 4, 'scale tuning (cent, in every octave)');
    for i := 0 to 11 do
    begin
      lX := cLeft + i * cStep;
      AddHead(lX, 110, cStep - 4, cNoteName[i]);
      FCell[i] := AddCell(TMc303ParamId(Ord(mpScaleTuningC) + i), FPart,
        lX + (cStep - 4 - cKnob) div 2, 140, cKnob);
      FCents[i] := AddLabel(lX, 202, cStep - 4, '', True, taCenter, 8);
    end;

    AddLabel(cLeft, 246, 12 * cStep,
      'Fine-tunes each note of the scale of the selected part, -64 to +63 cent. 0 is equal temperament.',
      False, taLeftJustify, 8);
    AddTitle(cLeft, 290, 3 * 108 - 8, 'examples (for the selected part)');
    for i := 0 to 2 do
    begin
      lButton := TGlassButton.Create(Self);
      lButton.Parent := Self;
      lButton.SetBounds(cLeft + i * 108, 312, 100, 30);
      lButton.Caption := cPresetName[i];
      lButton.Tag := i;
      lButton.OnClick := @PresetClick;
    end;
  end;
  UpdateTexts;
end;

{ De stemming van de noten van de gekozen part in cent onder de knoppen. }
procedure TScalePage.UpdateTexts;
var
  i, lCent: Integer;
begin
  for i := 0 to 11 do
  begin
    lCent := Registry.CachedValue(TMc303ParamId(Ord(mpScaleTuningC) + i), FPart) - $40;
    if lCent > 0 then
      FCents[i].Caption := '+' + IntToStr(lCent)
    else
      FCents[i].Caption := IntToStr(lCent);
  end;
end;

{ Laat alle knoppen de gekozen part tonen. }
procedure TScalePage.SelectPart(APart: Integer);
var
  i: Integer;
begin
  FPart := APart;
  if not FButtons[APart].Down then
    FButtons[APart].Down := True;
  for i := 0 to 11 do
    Registry.Rebind(FCell[i], TMc303ParamId(Ord(mpScaleTuningC) + i), FPart);
  UpdateTexts;
end;

procedure TScalePage.PartClick(Sender: TObject);
begin
  SelectPart((Sender as TGlassButton).Tag);
  RequestData;
end;

{ Een voorbeeldstemming: elke knop krijgt zijn waarde (en meldt hem als verandering van de gebruiker). }
procedure TScalePage.PresetClick(Sender: TObject);
var
  lPreset, i: Integer;
begin
  lPreset := (Sender as TGlassButton).Tag;
  for i := 0 to 11 do
    Registry.Bind[FCell[i]].Knob.Value := $40 + Mc303ScalePresets[lPreset, i];
end;

procedure TScalePage.RequestData;
begin
  Registry.NeedData(mpScaleTuningC, mpScaleTuningB, FPart);
end;

procedure TScalePage.ValuesChanged(AId: TMc303ParamId; APart: Integer);
begin
  if (AId >= mpScaleTuningC) and (AId <= mpScaleTuningB) and (APart = FPart) then
    UpdateTexts;
end;

end.
