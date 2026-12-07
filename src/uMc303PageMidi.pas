unit uMc303PageMidi;

{$mode objfpc}{$H+}

{ De pagina "MIDI setup": de gedeelde TRolandMidiView (hetzelfde scherm als het MIDI-tabblad van de
  VSR-880) met per instelling een regel (poort, MIDI OUT, MIDI IN, antwoordt de MC-303). Een klik op een
  regel doet iets: de poort kiezen of de test herhalen (OnCheckClick; het hoofdvenster of de host doet
  het eigenlijke werk). De pagina opent zelf geen MIDI: de regels komen van buiten (SetChecks, zie
  uMc303MidiChecks). }

interface

uses
  Classes, SysUtils, Forms, Controls, uRolandMidiCheck, uRolandMidiView, uMc303MidiChecks,
  uMc303Registry, uMc303Page;

type
  TMidiPage = class(TMc303Page)
  private
    FView: TRolandMidiView;
    function GetOnCheckClick: TMidiCheckClickEvent;
    procedure SetOnCheckClick(AValue: TMidiCheckClickEvent);
    function GetChecks: TMidiChecks;
    procedure ZoomView(APercent: Integer);
  protected
    procedure Build; override;
  public
    procedure SetChecks(const AChecks: TMidiChecks);
    procedure SetScale(APercent: Integer); override;
    property Checks: TMidiChecks read GetChecks;
    property View: TRolandMidiView read FView;
    property OnCheckClick: TMidiCheckClickEvent read GetOnCheckClick write SetOnCheckClick;
  end;

implementation

{$R *.lfm}

procedure TMidiPage.Build;
begin
  FView := TRolandMidiView.Create(Self);
  FView.ShowClose := False;                     // een vaste pagina: je kiest een ander tabblad
  FView.OkText := MC303_MIDI_OK_TEXT;
  FView.NotOkText := MC303_MIDI_NOT_OK_TEXT;
  FView.Parent := Self;
  FView.Align := alClient;
  FView.BorderSpacing.Around := 6;
  ZoomView(100);
end;

{ De weergave schaalt mee met het scherm en met de maat die de gebruiker kiest. }
procedure TMidiPage.ZoomView(APercent: Integer);
var
  lDpi: Single;
begin
  lDpi := 1;
  if Screen.PixelsPerInch > 96 then
    lDpi := Screen.PixelsPerInch / 96;
  FView.FixedScale := lDpi * APercent / 100;
  FView.Invalidate;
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
    ZoomView(APercent);
end;

end.
