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
  Classes, SysUtils, Forms, Controls, Graphics, uMc303Sysex, uMc303Registry, uMc303Scale;

type
  TMc303Page = class(TFrame)
  private
    FRegistry: TMc303Registry;
    FScaler: TMc303Scaler;
    FScale: Integer;
    function GetScale: Integer;
  protected
    { Zet de knoppen neer. Registry, BuildOwner en BuildParent staan klaar. }
    procedure Build; virtual;
    { Zet de maten van wat er nu is op de schaal (opnieuw), voor controls die later bijkomen. }
    procedure ApplyScale;
  public
    { Koppelt de pagina aan het register en bouwt hem. Roep dit aan nadat Parent gezet is. }
    destructor Destroy; override;
    procedure Setup(ARegistry: TMc303Registry);
    { Schaalt de pagina naar een percentage van het ontwerp (100 = zoals ontworpen). Zie uMc303Scale. }
    procedure SetScale(APercent: Integer); virtual;
    { De pagina wordt getoond (door de gebruiker gekozen): bouw wat nog moet en vraag wat in beeld is. }
    procedure Activate; virtual;
    { Vraagt (via Registry.NeedData en NeedRange) de waarden die nu in beeld zijn en die niet bij het
      verbinden al zijn opgevraagd. Doet standaard niets. }
    procedure RequestData; virtual;
    { Er is ergens een waarde veranderd (door de gebruiker of van de MC-303): ververs wat daarvan
      afhangt. Doet standaard niets. }
    procedure ValuesChanged(AId: TMc303ParamId; APart: Integer); virtual;
    property Registry: TMc303Registry read FRegistry;
    property Scale: Integer read GetScale;
  end;

implementation

{$R *.lfm}

destructor TMc303Page.Destroy;
begin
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
    FScaler := TMc303Scaler.Create;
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

end.
