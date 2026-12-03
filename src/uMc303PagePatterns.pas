unit uMc303PagePatterns;

{$mode objfpc}{$H+}

{ De pagina "patterns": naslag voor wat de MC-303 in de Normal-modus kan, uit de handleiding (blz. 94-98):
  de preset patterns (A-01 t/m C-33), de preset phrases (E-01 t/m i-11) en de arpeggio-stijlen. Het zijn
  alleen lijsten om in te kijken en te doorzoeken: patronen, songs en de arpeggiator werken niet in
  Sound Module-modus (waar de editor voor is) en er is geen MIDI voor, dus er staan geen knoppen die
  iets naar de MC-303 sturen. Zie uMc303Patterns voor de gegevens. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, Graphics, uGlassButton, uMc303Patterns,
  uMc303Registry, uMc303Scale, uMc303Page;

type
  TPatternsMode = (pmPatterns, pmPhrases, pmArpeggio);

  TPatternsPage = class(TMc303Page)
  private
    FButtons: array[TPatternsMode] of TGlassButton;
    FList: TListView;
    FSearch: TEdit;
    FDetail: TLabel;
    FCount: TLabel;
    FMode: TPatternsMode;
    FColWidths: array[0..4] of Integer;           // de breedtes op 100%
    procedure ModeClick(Sender: TObject);
    procedure SearchChange(Sender: TObject);
    procedure SelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure SetColumns;
    procedure Fill;
    procedure ScaleColumns;
  protected
    procedure Build; override;
  public
    procedure SetScale(APercent: Integer); override;
    { Welke lijst in beeld is. }
    property Mode: TPatternsMode read FMode;
    property List: TListView read FList;
    property Search: TEdit read FSearch;
  end;

implementation

{$R *.lfm}

const
  cModeText: array[TPatternsMode] of string = ('patterns', 'phrases', 'arpeggio');

procedure TPatternsPage.Build;
var
  lMode: TPatternsMode;
begin
  for lMode := Low(TPatternsMode) to High(TPatternsMode) do
  begin
    FButtons[lMode] := TGlassButton.Create(Self);
    FButtons[lMode].Parent := Self;
    FButtons[lMode].SetBounds(16 + Ord(lMode) * 106, 8, 100, 30);
    FButtons[lMode].GroupIndex := 7;
    FButtons[lMode].Caption := cModeText[lMode];
    FButtons[lMode].Tag := Ord(lMode);
    FButtons[lMode].Down := (lMode = pmPatterns);
    FButtons[lMode].OnClick := @ModeClick;
  end;
  Registry.AddLabel(520, 16, 56, 'search', True, taRightJustify);
  FSearch := TEdit.Create(Self);
  FSearch.Parent := Self;
  FSearch.SetBounds(584, 12, 200, 24);
  FSearch.TextHint := 'part of a name, number or type';
  FSearch.OnChange := @SearchChange;
  FCount := Registry.AddLabel(792, 16, 90, '', False, taLeftJustify);

  FList := TListView.Create(Self);
  FList.Parent := Self;
  FList.SetBounds(16, 48, 868, 354);
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.GridLines := True;
  FList.HideSelection := False;
  FList.OnSelectItem := @SelectItem;

  FDetail := Registry.AddLabel(16, 408, 868, '', True, taLeftJustify);
  Registry.AddLabel(16, 432, 868,
    'Reference only: patterns, songs and the arpeggiator work in Normal mode and cannot be edited over MIDI from here.',
    False, taLeftJustify, 8);
  FMode := pmPatterns;
  SetColumns;
  Fill;
end;

{ De kolommen van de gekozen lijst. }
procedure TPatternsPage.SetColumns;
const
  cNames: array[TPatternsMode, 0..4] of string = (
    ('No.', 'Tempo (BPM)', 'Measures', 'Name', 'Author'),
    ('No.', 'Category', 'Type', 'Measures', ''),
    ('Style', 'Motif', 'Beat pattern', 'Accent rate', 'Shuffle rate'));
  cWidths: array[TPatternsMode, 0..4] of Integer = (
    (70, 100, 80, 300, 200),
    (70, 160, 260, 90, 0),
    (150, 310, 180, 90, 90));
var
  i: Integer;
begin
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    FList.Columns.Clear;
    for i := 0 to 4 do
    begin
      FColWidths[i] := cWidths[FMode, i];
      if cNames[FMode, i] <> '' then
        with FList.Columns.Add do
          Caption := cNames[FMode, i];
    end;
  finally
    FList.Items.EndUpdate;
  end;
  ScaleColumns;
end;

procedure TPatternsPage.ScaleColumns;
var
  i: Integer;
begin
  for i := 0 to FList.Columns.Count - 1 do
    FList.Columns[i].Width := ScaleValue(FColWidths[i], Scale);
end;

{ Of een regel (alle kolommen aan elkaar) de zoektekst bevat; hoofdletters tellen niet. }
function Matches(const AText, AFilter: string): Boolean;
begin
  Result := (AFilter = '') or (Pos(LowerCase(AFilter), LowerCase(AText)) > 0);
end;

procedure TPatternsPage.Fill;
var
  i, lShown, lTotal: Integer;
  lItem: TListItem;
  lFilter: string;
begin
  lFilter := Trim(FSearch.Text);
  lShown := 0;
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    case FMode of
      pmPatterns:
        begin
          lTotal := MC303_PRESET_PATTERNS;
          for i := 0 to MC303_PRESET_PATTERNS - 1 do
            with Mc303PresetPatterns[i] do
              if Matches(No + ' ' + Tempo + ' ' + Name + ' ' + Author, lFilter) then
              begin
                lItem := FList.Items.Add;
                lItem.Caption := No;
                lItem.SubItems.Add(Tempo);
                lItem.SubItems.Add(IntToStr(Measures));
                lItem.SubItems.Add(Name);
                lItem.SubItems.Add(Author);
                Inc(lShown);
              end;
        end;
      pmPhrases:
        begin
          lTotal := MC303_PRESET_PHRASES;
          for i := 0 to MC303_PRESET_PHRASES - 1 do
            with Mc303PresetPhrases[i] do
              if Matches(No + ' ' + Category + ' ' + PhraseType, lFilter) then
              begin
                lItem := FList.Items.Add;
                lItem.Caption := No;
                lItem.SubItems.Add(Category);
                lItem.SubItems.Add(PhraseType);
                lItem.SubItems.Add(IntToStr(Measures));
                Inc(lShown);
              end;
        end;
    else
      lTotal := MC303_ARPEGGIO_STYLES;
      for i := 0 to MC303_ARPEGGIO_STYLES - 1 do
        with Mc303ArpeggioStyles[i] do
          if Matches(Style + ' ' + Mc303ArpeggioMotifText(Motif) + ' ' + Beat, lFilter) then
          begin
            lItem := FList.Items.Add;
            lItem.Caption := Style;
            lItem.SubItems.Add(Mc303ArpeggioMotifText(Motif));
            lItem.SubItems.Add(Beat);
            lItem.SubItems.Add(Accent);
            lItem.SubItems.Add(Shuffle);
            Inc(lShown);
          end;
    end;
  finally
    FList.Items.EndUpdate;
  end;
  FCount.Caption := Format('%d of %d', [lShown, lTotal]);
  FDetail.Caption := '';
end;

procedure TPatternsPage.ModeClick(Sender: TObject);
begin
  FMode := TPatternsMode((Sender as TGlassButton).Tag);
  SetColumns;
  Fill;
end;

procedure TPatternsPage.SearchChange(Sender: TObject);
begin
  Fill;
end;

{ Onder de lijst: de volledige tekst van de gekozen regel (bij een arpeggio-stijl alle motieven). }
procedure TPatternsPage.SelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if (Item = nil) or not Selected then Exit;
  case FMode of
    pmPatterns:
      FDetail.Caption := Format('%s  %s, %s BPM, %s measures, by %s', [Item.Caption, Item.SubItems[2],
        Item.SubItems[0], Item.SubItems[1], Item.SubItems[3]]);
    pmPhrases:
      FDetail.Caption := Format('%s  %s: %s, %s measures', [Item.Caption, Item.SubItems[0],
        Item.SubItems[1], Item.SubItems[2]]);
  else
    FDetail.Caption := Format('%s: motifs %s; beat pattern %s', [Item.Caption, Item.SubItems[0],
      Item.SubItems[1]]);
  end;
end;

procedure TPatternsPage.SetScale(APercent: Integer);
begin
  inherited SetScale(APercent);
  ScaleColumns;                                    // de kolombreedtes schalen niet vanzelf mee
end;

end.
