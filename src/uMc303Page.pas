unit uMc303Page;

{$mode objfpc}{$H+}

{ De basis van een pagina van de editor: een frame dat zijn knoppen bouwt met het gedeelde register en
  dat het scherm (TMc303Frame) kan tonen, verbergen en iets vragen.

  Een pagina is een eigen frame in een eigen unit, zodat hij los te bouwen, te testen en in een host
  (zoals de VSR-880) in te laden is zonder de rest. Een nieuwe pagina maak je zo:
    - maak een frame dat van TMc303Page erft en overschrijf Build;
    - zet in Build de knoppen neer met Registry.AddKnob, CreateKnob, ... (BuildOwner en BuildParent
      staan al goed: de pagina zelf);
    - overschrijf RequestData als de pagina meer wil weten dan wat bij het verbinden al gevraagd is. }

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls, Graphics, uKnob, uFader, uSegDisplay, uLedSwitch,
  uMc303Sysex, uMc303Registry, uScaler;

type
  TMc303Page = class(TFrame)
  private
    FRegistry: TMc303Registry;
    FScaler: TScaler;
    FScale: Integer;
    FBand: TShape;                              // de lichtere baan achter de rij waar de muis boven staat
    FLit: TFPList;                              // de besturingen die nu op de baan staan
    FLitOn: Boolean;
    FLitRow: Integer;
    FUnlightQueued: Boolean;
    function GetScale: Integer;
    procedure ClearLit;
    procedure AsyncUnlight(AData: PtrInt);
  protected
    { Zet de knoppen neer. Registry, BuildOwner en BuildParent staan klaar. }
    procedure Build; virtual;
    { Zet de maten van wat er nu is op de schaal (opnieuw), voor controls die later bijkomen. }
    procedure ApplyScale;
    { De rij waar binding ABind in staat (bijvoorbeeld het part, of de noot), of -1: dan licht er niets
      op. Bindings met dezelfde rij lichten samen op. Doet standaard -1. }
    function RowOf(const ABind: TBinding): Integer; virtual;
  public
    { Koppelt de pagina aan het register en bouwt hem. Roep dit aan nadat Parent gezet is. }
    destructor Destroy; override;
    procedure Setup(ARegistry: TMc303Registry);
    { Schaalt de pagina naar een percentage van het ontwerp (100 = zoals ontworpen). Zie uScaler. }
    procedure SetScale(APercent: Integer); virtual;
    { De pagina wordt getoond (door de gebruiker gekozen): bouw wat nog moet en vraag wat in beeld is. }
    procedure Activate; virtual;
    { Vraagt (via Registry.NeedData en NeedRange) de waarden die nu in beeld zijn en die niet bij het
      verbinden al zijn opgevraagd. Doet standaard niets. }
    procedure RequestData; virtual;
    { Er is ergens een waarde veranderd (door de gebruiker of van de MC-303): ververs wat daarvan
      afhangt. Doet standaard niets. }
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); virtual;
    { De muis staat boven binding AIndex van het register (-1: weg). Als die op deze pagina staat licht
      zijn rij op; weggaan dooft hem (vertraagd, zodat het niet flikkert tussen twee knoppen). }
    procedure Hover(AIndex: Integer);
    { Licht de rij ARow op (-1 doet het uit). }
    procedure LightRow(ARow: Integer);
    { De rij die nu oplicht, of -1. }
    function LitRow: Integer;
    property Registry: TMc303Registry read FRegistry;
    property Scale: Integer read GetScale;
  end;

implementation

{$R *.lfm}

destructor TMc303Page.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  FLit.Free;
  FScaler.Free;
  inherited Destroy;
end;

function TMc303Page.GetScale: Integer;
begin
  if FScale = 0 then
    Result := 100
  else
    Result := FScale;
end;

procedure TMc303Page.SetScale(APercent: Integer);
begin
  if FScaler = nil then
    FScaler := TScaler.Create;
  FScale := APercent;
  FScaler.Apply(Self, APercent);
end;

procedure TMc303Page.ApplyScale;
begin
  if FScaler <> nil then
    FScaler.Apply(Self, FScale);
end;

procedure TMc303Page.Setup(ARegistry: TMc303Registry);
begin
  FRegistry := ARegistry;
  Color := cPanelGrey;
  FRegistry.BuildOwner := Self;
  FRegistry.BuildParent := Self;
  Build;
end;

procedure TMc303Page.Build;
begin
end;

procedure TMc303Page.Activate;
begin
  RequestData;
end;

procedure TMc303Page.RequestData;
begin
end;

procedure TMc303Page.ValuesChanged(AId: TMc303ParamId; APart: Integer);
begin
end;
{ ---- de rij waar de muis boven staat ---- }

const
  cRowLight = TColor($BCB8B8);                  // net lichter dan het paneelgrijs

function BindControl(const ABind: TBinding): TControl;
begin
  if ABind.Knob <> nil then Result := ABind.Knob
  else if ABind.Fader <> nil then Result := ABind.Fader
  else if ABind.Switch <> nil then Result := ABind.Switch
  else if ABind.Choice <> nil then Result := ABind.Choice
  else Result := ABind.Box;
end;

function TMc303Page.RowOf(const ABind: TBinding): Integer;
begin
  Result := -1;
end;

function TMc303Page.LitRow: Integer;
begin
  if FLitOn then
    Result := FLitRow
  else
    Result := -1;
end;

procedure TMc303Page.ClearLit;
var
  i: Integer;
  lCtl: TObject;
begin
  if FLit <> nil then
    for i := 0 to FLit.Count - 1 do
    begin
      lCtl := TObject(FLit[i]);
      if lCtl is TKnob then
        TKnob(lCtl).ParentColor := True
      else if lCtl is TFader then
        TFader(lCtl).ParentColor := True
      else if lCtl is TSegDisplay then
        TSegDisplay(lCtl).BackColor := clNone
      else if lCtl is TLedSwitch then
        TLedSwitch(lCtl).BackColor := clNone;
    end;
  if FLit <> nil then
    FLit.Clear;
  FLitOn := False;
  if FBand <> nil then
    FBand.Visible := False;
end;

procedure TMc303Page.LightRow(ARow: Integer);
var
  i, lTop, lBottom: Integer;
  lBind: TBinding;
  lCtl, lFirst: TControl;

  procedure Take(ACtl: TControl);
  begin
    if (ACtl = nil) or (ACtl.Parent <> lFirst.Parent) then Exit;
    if ACtl.Top < lTop then lTop := ACtl.Top;
    if ACtl.Top + ACtl.Height > lBottom then lBottom := ACtl.Top + ACtl.Height;
    FLit.Add(ACtl);
  end;

begin
  if FLit = nil then
    FLit := TFPList.Create;
  if ARow = LitRow then Exit;
  ClearLit;
  if (ARow < 0) or (FRegistry = nil) then Exit;

  // de besturingen van de rij en de plek die ze samen innemen
  lFirst := nil;
  lTop := 0;
  lBottom := 0;
  for i := 0 to FRegistry.Count - 1 do
  begin
    lBind := FRegistry.Bind[i];
    lCtl := BindControl(lBind);
    if (lCtl = nil) or (lCtl.Owner <> Self) or (RowOf(lBind) <> ARow) then Continue;
    if lFirst = nil then
    begin
      lFirst := lCtl;
      lTop := lCtl.Top;
      lBottom := lCtl.Top + lCtl.Height;
    end;
    Take(lCtl);
    Take(lBind.Display);
  end;
  if lFirst = nil then Exit;

  if FBand = nil then
  begin
    FBand := TShape.Create(Self);
    FBand.Shape := stRectangle;
    FBand.Pen.Style := psClear;
    FBand.Brush.Color := cRowLight;
    FBand.Tag := cScaleSkipTag;                  // de baan wordt bij elke rij opnieuw neergezet
    FBand.Anchors := [akLeft, akTop, akRight];
  end;
  FBand.Parent := lFirst.Parent;
  FBand.SetBounds(0, lTop - 3, lFirst.Parent.ClientWidth, lBottom - lTop + 6);
  FBand.SendToBack;
  FBand.Visible := True;

  for i := 0 to FLit.Count - 1 do
  begin
    lCtl := TControl(FLit[i]);
    if lCtl is TKnob then
      TKnob(lCtl).Color := cRowLight
    else if lCtl is TFader then
      TFader(lCtl).Color := cRowLight
    else if lCtl is TSegDisplay then
      TSegDisplay(lCtl).BackColor := cRowLight
    else if lCtl is TLedSwitch then
      TLedSwitch(lCtl).BackColor := cRowLight;
  end;
  FLitRow := ARow;
  FLitOn := True;
end;

procedure TMc303Page.AsyncUnlight(AData: PtrInt);
begin
  if FUnlightQueued then
  begin
    FUnlightQueued := False;
    LightRow(-1);
  end;
end;

procedure TMc303Page.Hover(AIndex: Integer);
var
  lBind: TBinding;
  lCtl: TControl;
begin
  if AIndex < 0 then
  begin
    if FLitOn and not FUnlightQueued then
    begin
      FUnlightQueued := True;
      Application.QueueAsyncCall(@AsyncUnlight, 0);
    end;
    Exit;
  end;
  FUnlightQueued := False;
  if (FRegistry = nil) or (AIndex >= FRegistry.Count) then Exit;
  lBind := FRegistry.Bind[AIndex];
  lCtl := BindControl(lBind);
  if (lCtl <> nil) and (lCtl.Owner = Self) then
    LightRow(RowOf(lBind))
  else
    LightRow(-1);
end;


end.
