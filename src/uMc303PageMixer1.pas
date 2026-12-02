unit uMc303PageMixer1;

{$mode objfpc}{$H+}

{ De pagina "mixer setup 1": per part (1..16) de aan/uit-schakelaar (Rx. note message), het instrument,
  het level (een fader), pan, TVF cutoff en resonance, envelope attack, decay en release, vibrato rate,
  depth en delay, en de sends naar chorus en reverb.

  Het instrument is de naam van de toon in een lichtblauw vakje (bij een ritmepart de naam van de
  ritmeset). Klikken opent een menu met een submenu per bank. De delen heten hier 1..16 en zijn de
  MIDI-kanalen van de sound module-modus. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, Menus, uKnobPaint, uMc303Sysex,
  uMc303Tones, uMc303Registry, uMc303Page;

type
  TMixer1Page = class(TMc303Page)
  private
    FToneMenu: TPopupMenu;
    FToneMenuIndex: Integer;                    // de binding van het vakje waar het menu voor open is
    procedure BuildToneMenu;
    procedure BoxClick(Sender: TObject);
    procedure ToneMenuClick(Sender: TObject);
    procedure RefreshTone(APart: Integer);
  protected
    procedure Build; override;
    function RowOf(const ABind: TBinding): Integer; override;
  public
    { Kiest een instrument voor een part: AValue is CC#00 * 128 + (PC - 1), zie uMc303Tones. Dit is
      wat het keuzemenu doet; het zet de naam in het vakje en meldt het als verandering door de
      gebruiker. }
    procedure SelectTone(APart, AValue: Integer);
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); override;
  end;

implementation

{$R *.lfm}


{ Een rij is een part. }
function TMixer1Page.RowOf(const ABind: TBinding): Integer;
begin
  if Mc303Params[ABind.Id].Scope = msPart then
    Result := ABind.Part
  else
    Result := -1;
end;

const
  cRhythmTag = 100000;                // Tag van een ritmeset in het menu: cRhythmTag + PC

procedure TMixer1Page.Build;
const
  cCols = 12;
  cRowTop = 40;
  cRowHeight = 24;
  cKnob = 22;
  cColId: array[0..cCols - 1] of TMc303ParamId = (
    mpPartLevel, mpPartPan, mpToneCutoff, mpToneResonance, mpToneAttack, mpToneDecay,
    mpToneRelease, mpToneVibratoRate, mpToneVibratoDepth, mpToneVibratoDelay, mpChorusSend,
    mpReverbSend);
  cFader = 82;                       // de level is een fader van deze breedte
  cColX: array[0..cCols - 1] of Integer = (
    264, 362, 414, 450, 506, 542, 578, 634, 670, 706, 762, 798);
  cColW: array[0..cCols - 1] of Integer = (
    cFader, cKnob, cKnob, cKnob, cKnob, cKnob, cKnob, cKnob, cKnob, cKnob, cKnob, cKnob);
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
  BuildToneMenu;
  with Registry do
  begin
    AddLabel(0, 4, 42, 'part', True, taCenter);
    AddLabel(44, 4, 28, 'on', True, taCenter);
    AddLabel(74, 4, 170, 'instrument', True, taCenter);
    for i := 0 to cGroups - 1 do
    begin
      // het kopje midden boven zijn kolommen, zo breed als de tekst nodig heeft
      lLeft := cColX[cGroupFrom[i]] - 6;
      lRight := cColX[cGroupTo[i]] + cColW[cGroupTo[i]] + 6;
      lWidth := lRight - lLeft;
      if lWidth < Length(cGroupText[i]) * 7 + 8 then
        lWidth := Length(cGroupText[i]) * 7 + 8;
      AddLabel((lLeft + lRight) div 2 - lWidth div 2, 4, lWidth, cGroupText[i], True, taCenter);
    end;
    for i := 0 to cCols - 1 do
      AddLabel(cColX[i] - 8, 20, cColW[i] + 16, cColHead[i], False, taCenter, 7);

    for lPart := 1 to MC303_PARTS do
    begin
      lY := cRowTop + (lPart - 1) * cRowHeight;
      AddLabel(10, lY + 3, 26, IntToStr(lPart), True, taRightJustify);

      CreateSwitch(mpRxNoteMessage, lPart, 50, lY + 6);

      // de naam van het instrument; klikken opent het keuzemenu
      CreateToneBox(lPart, 74, lY + 1, 170, 21, @BoxClick);

      for i := 0 to cCols - 1 do
        if cColId[i] = mpPartLevel then
          CreateFader(cColId[i], lPart, cColX[i], lY + 2, cColW[i], 20)  // het volume is een fader
        else
          CreateKnob(cColId[i], lPart, cColX[i], lY, cKnob, cKnob, ksDial, []);
    end;
  end;
end;

{ ---- de instrumenten ---- }

{ Een regel in een menu: een & in een naam (Brass&Strings) zou anders een sneltoets zijn. }
function MenuText(const AName: string): string;
begin
  Result := StringReplace(AName, '&', '&&', [rfReplaceAll]);
end;

{ Het keuzemenu: een submenu per bank met zijn tonen, en een submenu met de ritmesets. }
procedure TMixer1Page.BuildToneMenu;
var
  lBank, i: Integer;
  lParent, lItem: TMenuItem;
begin
  FToneMenu := TPopupMenu.Create(Self);
  for lBank := 1 to MC303_BANKS do
  begin
    lParent := TMenuItem.Create(FToneMenu);
    lParent.Caption := Format('%.2d  %s', [lBank, MenuText(Mc303BankName[lBank])]);
    FToneMenu.Items.Add(lParent);
    for i := Low(Mc303Tones) to High(Mc303Tones) do
      if Mc303Tones[i].Bank = lBank then
      begin
        lItem := TMenuItem.Create(FToneMenu);
        lItem.Caption := MenuText(Mc303Tones[i].Name);
        lItem.Tag := Mc303ToneValue(Mc303Tones[i].Cc0, Mc303Tones[i].Pc);
        lItem.OnClick := @ToneMenuClick;
        lParent.Add(lItem);
      end;
  end;
  lParent := TMenuItem.Create(FToneMenu);
  lParent.Caption := 'Rhythm sets (for a rhythm part)';
  FToneMenu.Items.Add(lParent);
  for i := Low(Mc303RhythmSets) to High(Mc303RhythmSets) do
  begin
    lItem := TMenuItem.Create(FToneMenu);
    lItem.Caption := MenuText(Mc303RhythmSets[i].Name);
    lItem.Tag := cRhythmTag + Mc303RhythmSets[i].Pc;
    lItem.OnClick := @ToneMenuClick;
    lParent.Add(lItem);
  end;
end;

procedure TMixer1Page.BoxClick(Sender: TObject);
begin
  FToneMenuIndex := (Sender as TPanel).Tag;
  FToneMenu.PopUp(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TMixer1Page.ToneMenuClick(Sender: TObject);
var
  lTag, lPart, lValue: Integer;
begin
  lTag := (Sender as TMenuItem).Tag;
  lPart := Registry.Bind[FToneMenuIndex].Part;
  if lTag >= cRhythmTag then
    // een ritmeset kiest alleen het programmanummer; het bankgetal blijft zoals het was
    lValue := Mc303ToneValue(Mc303ToneCc0(Registry.CachedValue(mpToneNumber, lPart)),
      lTag - cRhythmTag)
  else
    lValue := lTag;
  SelectTone(lPart, lValue);
end;

procedure TMixer1Page.SelectTone(APart, AValue: Integer);
var
  lIndex: Integer;
begin
  lIndex := Registry.FindBox(APart);
  if lIndex < 0 then Exit;
  Registry.ShowOn(lIndex, AValue);
  Registry.ApplyValue(lIndex, AValue);
end;

{ Ververst het vakje van een part, bijvoorbeeld als bekend wordt dat het een ritmepart is. }
procedure TMixer1Page.RefreshTone(APart: Integer);
var
  lIndex: Integer;
begin
  lIndex := Registry.FindBox(APart);
  if lIndex >= 0 then
    Registry.ShowOn(lIndex, Registry.CachedValue(mpToneNumber, APart));
end;

procedure TMixer1Page.ValuesChanged(AId: TMc303ParamId; APart: Integer);
begin
  if AId = mpUseForRhythm then
    RefreshTone(APart);                         // een ritmepart toont de naam van een ritmeset
end;

end.
