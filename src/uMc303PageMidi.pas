unit uMc303PageMidi;

{$mode objfpc}{$H+}

{ De pagina "MIDI setup", hetzelfde scherm als het MIDI-tabblad van de VSR-880: een oranje vlak met
  zwarte tekst en per instelling een regel (poort, MIDI OUT, MIDI IN, antwoordt de MC-303) met wat er nu
  staat, hoe je het oplost als het niet klopt, en rechts een vinkje of een rood kruisje. Een klik op een
  regel doet iets: de poort kiezen of de test herhalen (OnCheckClick; het hoofdvenster of de host doet
  het eigenlijke werk). De pagina opent zelf geen MIDI: de regels komen van buiten (SetChecks, zie
  uMc303MidiChecks).

  De maten zijn die van de VSR (kop 28, regel 62 hoog) maal Zoom, zodat de pagina mee kan schalen. }

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Types, LCLType, uMc303MidiChecks, uMc303Registry,
  uMc303Page;

type
  TMidiCheckClickEvent = procedure(Sender: TObject; AIndex: Integer) of object;

  { Het oranje vlak met de regels. }
  TMidiCheckView = class(TCustomControl)
  private
    FChecks: TMidiChecks;
    FZoom: Double;
    FOnCheckClick: TMidiCheckClickEvent;
    function CheckRect(AIndex: Integer): TRect;
    function Px(AValue: Integer): Integer;
    procedure SetZoom(AValue: Double);
    procedure DrawText(const AText: string; ALeft, ATop, ARight, AHeight: Integer; ABold: Boolean);
    procedure DrawLines(const AText: string; ALeft, ATop, ARight, AStep, AHeight: Integer);
    procedure DrawCheck(const ARect: TRect; AOk: Boolean);
    procedure DrawMidiIcon(ACenterX, ACenterY, ARadius: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetChecks(const AChecks: TMidiChecks);
    property Checks: TMidiChecks read FChecks;
    property Zoom: Double read FZoom write SetZoom;
    property OnCheckClick: TMidiCheckClickEvent read FOnCheckClick write FOnCheckClick;
  end;

  TMidiPage = class(TMc303Page)
  private
    FView: TMidiCheckView;
    function GetOnCheckClick: TMidiCheckClickEvent;
    procedure SetOnCheckClick(AValue: TMidiCheckClickEvent);
    function GetChecks: TMidiChecks;
  protected
    procedure Build; override;
  public
    procedure SetChecks(const AChecks: TMidiChecks);
    procedure SetScale(APercent: Integer); override;
    property Checks: TMidiChecks read GetChecks;
    property View: TMidiCheckView read FView;
    property OnCheckClick: TMidiCheckClickEvent read GetOnCheckClick write SetOnCheckClick;
  end;

const
  cMidiOrange = TColor($0098FF);       // $FF9800 als RGB: het oranje van de VSR-880 (clWarn)
  cMidiOrangeDark = TColor($007FD9);   // $D97F00 (clWarnDark)
  cMidiRed = TColor($0000E0);          // $E00000 als RGB: het kruisje

implementation

{$R *.lfm}

const
  cHeaderH = 28;                       // de maten van het MIDI-tabblad van de VSR
  cCheckH = 62;
  cFooterH = 32;

{ ---- TMidiCheckView ---- }

constructor TMidiCheckView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FZoom := 1;
  DoubleBuffered := True;
  Cursor := crHandPoint;
  ControlStyle := ControlStyle + [csOpaque];
end;

function TMidiCheckView.Px(AValue: Integer): Integer;
begin
  Result := Round(AValue * FZoom);
end;

procedure TMidiCheckView.SetZoom(AValue: Double);
begin
  if AValue < 0.2 then AValue := 0.2;
  if FZoom = AValue then Exit;
  FZoom := AValue;
  Invalidate;
end;

procedure TMidiCheckView.SetChecks(const AChecks: TMidiChecks);
begin
  if MidiChecksEqual(FChecks, AChecks) then Exit;
  FChecks := Copy(AChecks);
  Invalidate;
end;

function TMidiCheckView.CheckRect(AIndex: Integer): TRect;
begin
  Result := Rect(Px(6), Px(cHeaderH + 6 + AIndex * cCheckH), Width - Px(6),
    Px(cHeaderH + 6 + (AIndex + 1) * cCheckH - 4));
end;

procedure TMidiCheckView.DrawText(const AText: string; ALeft, ATop, ARight, AHeight: Integer;
  ABold: Boolean);
var
  lRect: TRect;
begin
  Canvas.Font.Height := -AHeight;
  if ABold then
    Canvas.Font.Style := [fsBold]
  else
    Canvas.Font.Style := [];
  Canvas.Font.Color := clBlack;
  lRect := Rect(ALeft, ATop, ARight, ATop + AHeight + Px(6));
  Canvas.TextRect(lRect, ALeft, ATop, AText);
end;

{ De tekst met '|' als regeleinde, elke regel AStep lager. }
procedure TMidiCheckView.DrawLines(const AText: string; ALeft, ATop, ARight, AStep, AHeight: Integer);
var
  lRest, lLine: string;
  lPos, lY: Integer;
begin
  lRest := AText;
  lY := ATop;
  while lRest <> '' do
  begin
    lPos := Pos('|', lRest);
    if lPos = 0 then
    begin
      lLine := lRest;
      lRest := '';
    end
    else
    begin
      lLine := Copy(lRest, 1, lPos - 1);
      lRest := Copy(lRest, lPos + 1, MaxInt);
    end;
    DrawText(lLine, ALeft, lY, ARight, AHeight, False);
    Inc(lY, AStep);
  end;
end;

{ Vinkje (klopt) of kruisje (klopt niet), in een vierkantje rechts van de regel. }
procedure TMidiCheckView.DrawCheck(const ARect: TRect; AOk: Boolean);
var
  lW, lH: Integer;
begin
  lW := ARect.Right - ARect.Left;
  lH := ARect.Bottom - ARect.Top;
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clBlack;
  Canvas.Pen.Width := Px(2);
  Canvas.RoundRect(ARect, Px(6), Px(6));
  if AOk then
  begin
    Canvas.Pen.Width := Px(3);
    Canvas.MoveTo(ARect.Left + lW * 20 div 100, ARect.Top + lH * 52 div 100);
    Canvas.LineTo(ARect.Left + lW * 40 div 100, ARect.Top + lH * 76 div 100);
    Canvas.LineTo(ARect.Left + lW * 80 div 100, ARect.Top + lH * 24 div 100);
  end
  else
  begin
    Canvas.Pen.Color := cMidiRed;
    Canvas.Pen.Width := Px(4);
    Canvas.MoveTo(ARect.Left + lW * 24 div 100, ARect.Top + lH * 24 div 100);
    Canvas.LineTo(ARect.Right - lW * 24 div 100, ARect.Bottom - lH * 24 div 100);
    Canvas.MoveTo(ARect.Right - lW * 24 div 100, ARect.Top + lH * 24 div 100);
    Canvas.LineTo(ARect.Left + lW * 24 div 100, ARect.Bottom - lH * 24 div 100);
  end;
end;

{ Klein MIDI-symbool: een DIN-connector, een rondje met vijf stipjes in een halve cirkel. }
procedure TMidiCheckView.DrawMidiIcon(ACenterX, ACenterY, ARadius: Integer);
var
  i, lX, lY, lDot: Integer;
  lAngle: Double;
begin
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clBlack;
  Canvas.Pen.Width := Px(2);
  Canvas.Ellipse(ACenterX - ARadius, ACenterY - ARadius, ACenterX + ARadius, ACenterY + ARadius);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := clBlack;
  lDot := Px(1) + 1;
  for i := 0 to 4 do
  begin
    lAngle := Pi * i / 4;
    lX := ACenterX + Round(Cos(lAngle) * ARadius * 0.55);
    lY := ACenterY - Round(Sin(lAngle) * ARadius * 0.55) + Round(ARadius * 0.2);
    Canvas.Ellipse(lX - lDot, lY - lDot, lX + lDot, lY + lDot);
  end;
  Canvas.Brush.Style := bsClear;
end;

procedure TMidiCheckView.Paint;
var
  i: Integer;
  lRect: TRect;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := cMidiOrange;
  Canvas.Pen.Color := clBlack;
  Canvas.Pen.Width := Px(2);
  Canvas.RoundRect(0, 0, Width, Height, Px(8), Px(8));

  DrawMidiIcon(Px(20), Px(cHeaderH) div 2, Px(9));
  DrawText('MIDI SETUP', Px(36), Px(6), Width - Px(40), Px(14), True);

  for i := 0 to High(FChecks) do
  begin
    lRect := CheckRect(i);
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := clBlack;
    Canvas.Pen.Width := 1;
    Canvas.RoundRect(lRect, Px(6), Px(6));
    DrawText(FChecks[i].Caption, lRect.Left + Px(10), lRect.Top + Px(4), lRect.Right - Px(44), Px(14),
      True);
    DrawLines(FChecks[i].Detail, lRect.Left + Px(10), lRect.Top + Px(21), lRect.Right - Px(44), Px(13),
      Px(11));
    if not FChecks[i].Ok then
      DrawLines(FChecks[i].Fix, lRect.Left + Px(10), lRect.Top + Px(35), lRect.Right - Px(8), Px(12),
        Px(10));
    DrawCheck(Rect(lRect.Right - Px(36), lRect.Top + Px(6), lRect.Right - Px(8), lRect.Top + Px(34)),
      FChecks[i].Ok);
  end;

  // de eindmelding onder de regels
  Canvas.Font.Height := -Px(14);
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := clBlack;
  Canvas.Brush.Style := bsClear;
  lRect := Rect(Px(10), Height - Px(cFooterH), Width - Px(10), Height - Px(8));
  DrawText(MidiChecksSummary(FChecks), lRect.Left, lRect.Top, lRect.Right, Px(13), True);
end;

procedure TMidiCheckView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button <> mbLeft then Exit;
  for i := 0 to High(FChecks) do
    if FChecks[i].Clickable and PtInRect(CheckRect(i), Point(X, Y)) and Assigned(FOnCheckClick) then
    begin
      FOnCheckClick(Self, i);
      Exit;
    end;
end;

{ ---- TMidiPage ---- }

procedure TMidiPage.Build;
begin
  FView := TMidiCheckView.Create(Self);
  FView.Parent := Self;
  FView.Align := alClient;
  FView.BorderSpacing.Around := 6;
end;

procedure TMidiPage.SetChecks(const AChecks: TMidiChecks);
begin
  if FView <> nil then
    FView.SetChecks(AChecks);
end;

function TMidiPage.GetChecks: TMidiChecks;
begin
  if FView <> nil then
    Result := FView.Checks
  else
    SetLength(Result, 0);
end;

function TMidiPage.GetOnCheckClick: TMidiCheckClickEvent;
begin
  Result := FView.OnCheckClick;
end;

procedure TMidiPage.SetOnCheckClick(AValue: TMidiCheckClickEvent);
begin
  FView.OnCheckClick := AValue;
end;

procedure TMidiPage.SetScale(APercent: Integer);
begin
  inherited SetScale(APercent);
  if FView <> nil then
    FView.Zoom := APercent / 100;
end;

end.
