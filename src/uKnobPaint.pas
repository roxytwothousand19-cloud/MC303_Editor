unit uKnobPaint;

{$mode objfpc}{$H+}

{ Tekent een draaiknop op een BGRABitmap (gladde randen). Alleen de knob zelf: de teksten rond een
  keuzeknop zet de besturing erbij. De hoek komt uit uKnobModel (met de klok mee vanaf 12 uur).

  Twee uitvoeringen, zoals in het oude programma:
    ksDial      een ronde zwarte knop met een ring van streepjes en een rode stip;
    ksSelector  een grotere knop met een wit streepje en een rode stip, voor een keuze uit een
                paar standen (de namen staan eromheen). }

interface

uses
  Classes, Math, BGRABitmap, BGRABitmapTypes, uKnobModel;

type
  TKnobStyle = (ksDial, ksSelector);

const
  KNOB_DIAL_TICKS = 21;

{ AArea is het vierkant waarin de knop komt; het middelpunt en de straal volgen daaruit. }
procedure DrawKnob(ABmp: TBGRABitmap; const AArea: TRect; AAngleDeg: Double;
  AStyle: TKnobStyle; AFocused: Boolean = False; AEnabled: Boolean = True);

implementation

procedure DrawKnob(ABmp: TBGRABitmap; const AArea: TRect; AAngleDeg: Double;
  AStyle: TKnobStyle; AFocused: Boolean; AEnabled: Boolean);
var
  lCx, lCy, lR: Single;
  lLine, lBody, lRed, lFocus: TBGRAPixel;
  i, lTicks: Integer;
  lA, lSin, lCos: Double;

  procedure Radial(AFrom, ATo: Single; ADeg: Double; AColor: TBGRAPixel; AWidth: Single);
  var
    lS, lC: Double;
  begin
    lS := Sin(DegToRad(ADeg));
    lC := Cos(DegToRad(ADeg));
    ABmp.DrawLineAntialias(lCx + lR * AFrom * lS, lCy - lR * AFrom * lC,
      lCx + lR * ATo * lS, lCy - lR * ATo * lC, AColor, AWidth);
  end;

begin
  lCx := (AArea.Left + AArea.Right) / 2;
  lCy := (AArea.Top + AArea.Bottom) / 2;
  lR := Min(AArea.Right - AArea.Left, AArea.Bottom - AArea.Top) / 2 - 0.5;
  if lR < 4 then Exit;

  if AEnabled then
  begin
    lLine := BGRA(235, 235, 235);
    lBody := BGRA(16, 16, 16);
    lRed := BGRA(228, 20, 20);
  end
  else
  begin
    lLine := BGRA(150, 150, 150);
    lBody := BGRA(70, 70, 70);
    lRed := BGRA(130, 60, 60);
  end;
  lFocus := BGRA(90, 150, 255);

  lA := AAngleDeg;
  lSin := Sin(DegToRad(lA));
  lCos := Cos(DegToRad(lA));

  case AStyle of
    ksDial:
      begin
        // ring van streepjes langs de hele draaihoek; bij een kleine knop minder, anders loopt het
        // dicht
        lTicks := KNOB_DIAL_TICKS;
        if lR < 14 then lTicks := 11;
        for i := 0 to lTicks - 1 do
          Radial(0.80, 0.99, KNOB_START_DEG + KNOB_SWEEP_DEG * i / (lTicks - 1),
            lLine, Max(1.0, lR / 14));
        // het lichaam
        ABmp.FillEllipseAntialias(lCx, lCy, lR * 0.68, lR * 0.68, lBody);
        ABmp.EllipseAntialias(lCx, lCy, lR * 0.68, lR * 0.68, lLine, Max(1.0, lR / 16));
        // de rode stip
        ABmp.FillEllipseAntialias(lCx + lR * 0.46 * lSin, lCy - lR * 0.46 * lCos,
          Max(1.4, lR * 0.12), Max(1.4, lR * 0.12), lRed);
      end;
    ksSelector:
      begin
        ABmp.FillEllipseAntialias(lCx, lCy, lR * 0.88, lR * 0.88, lBody);
        ABmp.EllipseAntialias(lCx, lCy, lR * 0.88, lR * 0.88, lLine, Max(1.2, lR / 14));
        // het witte streepje, met de rode stip aan het uiteinde
        Radial(0.10, 0.74, lA, lLine, Max(2.0, lR * 0.20));
        ABmp.FillEllipseAntialias(lCx + lR * 0.50 * lSin, lCy - lR * 0.50 * lCos,
          lR * 0.12, lR * 0.12, lRed);
      end;
  end;

  if AFocused then
    ABmp.EllipseAntialias(lCx, lCy, lR, lR, lFocus, 1.2);
end;

end.
