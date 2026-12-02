unit uMc303PageDrum;

{$mode objfpc}{$H+}

{ De pagina "drum setup": de instellingen van de drumkaarten, per noot en per kaart (MAP 1 of MAP 2, te
  kiezen met de knop linksboven). Per noot (B-1 t/m B8, de noten die een ritmeset gebruikt): de noot
  die klinkt (pitch), level (een fader), pan (0 is willekeurig), reverb-send, chorus-send, assign group
  (0 is geen) en de schakelaars voor noot uit en noot aan.

  De rijen zijn veel knoppen: ze worden gebouwd als de pagina voor het eerst getoond wordt (Activate).
  Het openen van de pagina, of een andere kaart kiezen, leest de instellingen met acht berichten (een
  per instelling, voor alle 109 noten tegelijk, want de adressen van opeenvolgende noten liggen naast
  elkaar). De kaartkeuze en de kolomkoppen staan vast; de rijen schuiven in een schuifvlak. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, uKnob, uKnobPaint, uMc303Sysex,
  uMc303Tones, uMc303Registry, uMc303Page;

type
  { Een rij: de noot en de plekken van zijn 8 instellingen in het register. }
  TDrumRow = record
    Note: Integer;
    Idx: array[0..7] of Integer;
  end;

  TDrumPage = class(TMc303Page)
  private
    FMap: TKnob;                                // MAP 1 of MAP 2
    FScroll: TScrollBox;
    FRows: array of TDrumRow;                   // wordt bij de eerste keer tonen gebouwd
    procedure BuildRows;
    procedure MapChange(Sender: TObject);
    procedure RebindRows;
  protected
    procedure Build; override;
    function RowOf(const ABind: TBinding): Integer; override;
  public
    procedure Activate; override;
    procedure RequestData; override;
  end;

implementation

{$R *.lfm}


{ Een rij is een noot (de plek is kaart * 128 + noot). }
function TDrumPage.RowOf(const ABind: TBinding): Integer;
begin
  if Mc303Params[ABind.Id].Scope = msDrum then
    Result := ABind.Part mod MC303_DRUM_NOTES
  else
    Result := -1;
end;

const
  cFirstNote = 11;                    // de eerste en laatste noot van een ritmeset (B-1 t/m B8)
  cLastNote = 119;
  // de kolommen, in de volgorde van de instellingen (mpDrumPlayNote ..)
  cColX: array[0..7] of Integer = (90, 136, 378, 240, 286, 332, 436, 504);

procedure TDrumPage.Build;
const
  cHeads: array[0..7] of string = (
    'pitch', 'level', 'assign', 'pan', 'reverb', 'chorus', 'note off', 'note on');
var
  lHead: TPanel;
  i: Integer;
begin
  lHead := TPanel.Create(Self);
  lHead.Parent := Self;
  lHead.Align := alTop;
  lHead.Height := 92;
  lHead.BevelOuter := bvNone;
  lHead.ParentColor := False;
  lHead.Color := cPanelGrey;
  Registry.BuildParent := lHead;

  Registry.AddLabel(16, 2, 150, 'drum map', True, taCenter);
  FMap := TKnob.Create(Self);
  FMap.Parent := lHead;
  FMap.SetBounds(16, 16, 150, 48);
  FMap.Style := ksSelector;
  FMap.SetRange(0, MC303_DRUM_MAPS - 1, 0);
  FMap.SetValueSilent(0);
  FMap.Labels.Add('MAP 1');
  FMap.Labels.Add('MAP 2');
  FMap.OnChange := @MapChange;
  Registry.AddLabel(200, 20, 680,
    'A rhythm part plays its sounds from a drum map; mixer setup 2 sets which one ("rhythm use").',
    False, taLeftJustify, 8);
  Registry.AddLabel(200, 36, 680,
    'Per note: pitch (the note it plays), level, pan (0 = random), reverb and chorus send,',
    False, taLeftJustify, 8);
  Registry.AddLabel(200, 51, 680, 'assign group (0 = none) and the note off / note on switches.',
    False, taLeftJustify, 8);

  Registry.AddLabel(0, 70, 84, 'note', True, taCenter);
  for i := 0 to 7 do
    if i = 1 then
      Registry.AddLabel(cColX[i] - 4, 70, 98, cHeads[i], True, taCenter)
    else
      Registry.AddLabel(cColX[i] - 17, 70, 56, cHeads[i], True, taCenter, 8);

  FScroll := TScrollBox.Create(Self);
  FScroll.Parent := Self;
  FScroll.Align := alClient;
  FScroll.BorderStyle := bsNone;
  FScroll.ParentColor := False;
  FScroll.Color := cPanelGrey;
  FScroll.VertScrollBar.Tracking := True;
end;

procedure TDrumPage.BuildRows;
const
  cRowHeight = 24;
  cKnob = 22;
var
  lNote, lRow, lY, lSlot, lId: Integer;
  lParam: TMc303ParamId;
begin
  Registry.BuildOwner := Self;
  Registry.BuildParent := FScroll;
  FScroll.DisableAlign;
  try
    SetLength(FRows, cLastNote - cFirstNote + 1);
    for lNote := cFirstNote to cLastNote do
    begin
      lRow := lNote - cFirstNote;
      lY := 4 + lRow * cRowHeight;
      lSlot := Mc303DrumSlot(FMap.Value, lNote);
      FRows[lRow].Note := lNote;
      Registry.AddLabel(8, lY + 3, 76, Format('%d  %s', [lNote, Mc303NoteName(lNote)]), True,
        taLeftJustify);
      for lId := 0 to 7 do
      begin
        lParam := TMc303ParamId(Ord(mpDrumPlayNote) + lId);
        case lParam of
          mpDrumLevel:
            FRows[lRow].Idx[lId] := Registry.CreateFader(lParam, lSlot, cColX[lId], lY + 2, 90, 20).Tag;
          mpDrumRxNoteOff, mpDrumRxNoteOn:
            FRows[lRow].Idx[lId] := Registry.CreateSwitch(lParam, lSlot, cColX[lId], lY + 6).Tag;
        else
          FRows[lRow].Idx[lId] := Registry.CreateKnob(lParam, lSlot, cColX[lId], lY, cKnob, cKnob,
            ksDial, []).Tag;
        end;
      end;
    end;
  finally
    FScroll.EnableAlign;
  end;
  ApplyScale;                                   // de rijen zijn op 100% gebouwd: zet ze op de schaal
end;

{ Laat de rijen de gekozen kaart tonen. }
procedure TDrumPage.RebindRows;
var
  lRow, lId, lSlot: Integer;
begin
  for lRow := 0 to High(FRows) do
  begin
    lSlot := Mc303DrumSlot(FMap.Value, FRows[lRow].Note);
    for lId := 0 to 7 do
      Registry.Rebind(FRows[lRow].Idx[lId], TMc303ParamId(Ord(mpDrumPlayNote) + lId), lSlot);
  end;
end;

{ Vraagt de 8 instellingen voor alle noten van de gekozen kaart. }
procedure TDrumPage.RequestData;
var
  lId: Integer;
begin
  if Length(FRows) = 0 then Exit;
  for lId := 0 to 7 do
    Registry.NeedRange(TMc303ParamId(Ord(mpDrumPlayNote) + lId),
      Mc303DrumSlot(FMap.Value, cFirstNote), cLastNote - cFirstNote + 1);
end;

procedure TDrumPage.Activate;
begin
  if Length(FRows) = 0 then
    BuildRows;
  inherited Activate;
end;

procedure TDrumPage.MapChange(Sender: TObject);
begin
  if Length(FRows) = 0 then Exit;
  RebindRows;
  RequestData;
end;

end.
