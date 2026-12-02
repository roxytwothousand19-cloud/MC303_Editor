unit uMc303PageMixer2;

{$mode objfpc}{$H+}

{ De pagina "mixer setup 2": per part (1..16) de velocity sense (depth, offset), het toetsbereik (low,
  high), de controllernummers CC1 en CC2, de pitch (key shift en de fijne offset), of de part voor een
  ritmeset wordt gebruikt (off, map 1, map 2), de assign mode (single, limited-multi, full-multi) en 17
  aan/uit-schakelaars (A-Q): pitch bend, CAf, program change, control change, PAf, note message, RPN,
  NRPN, modulation, volume, panpot, expression, hold 1, portamento, sostenuto, soft en poly (aan) of
  mono (uit).

  Bij het openen van de pagina wordt elke part met een opvraging van 33 bytes (1x 03 t/m 1x 23) gelezen. }

interface

uses
  Classes, SysUtils, Forms, Controls, uKnob, uKnobPaint, uMc303Sysex, uMc303Registry, uMc303Page;

type
  TMixer2Page = class(TMc303Page)
  protected
    procedure Build; override;
    function RowOf(const ABind: TBinding): Integer; override;
  public
    procedure RequestData; override;
  end;

implementation

{$R *.lfm}


{ Een rij is een part. }
function TMixer2Page.RowOf(const ABind: TBinding): Integer;
begin
  if Mc303Params[ABind.Id].Scope = msPart then
    Result := ABind.Part
  else
    Result := -1;
end;

procedure TMixer2Page.Build;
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
begin
  with Registry do
  begin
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
        CreateSwitch(cSwitchId[i], lPart, cSwitchLeft + i * cSwitchStep - 1, lY + 6);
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
end;

{ Alle part-instellingen van 1x 03 t/m 1x 23 in een opvraging per part. }
procedure TMixer2Page.RequestData;
var
  lPart: Integer;
begin
  for lPart := 1 to MC303_PARTS do
    Registry.NeedData(mpRxPitchBend, mpRxBankSelect, lPart);
end;

end.
