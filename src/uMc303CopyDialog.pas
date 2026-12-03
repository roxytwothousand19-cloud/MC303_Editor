unit uMc303CopyDialog;

{$mode objfpc}{$H+}

{ Het venstertje "Copy part": van welke part naar welke part (of naar alle andere parts) de instellingen
  gekopieerd worden. Het heeft geen eigen werking: de aanroeper doet het kopieren (zie
  TMc303Frame.CopyPart). }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, Dialogs, uGlassButton, uChoiceBox,
  uMc303Registry;

{ Toont het venstertje. AFromPart is de part die voorgesteld wordt. Bij True is AFromPart de gekozen
  bron en ATo de gekozen bestemming: 1..16, of 0 voor alle andere parts. }
function AskCopyPart(ADefaultFrom: Integer; out AFromPart, ATo: Integer): Boolean;

implementation

type
  TCopyDialog = class(TForm)
  private
    FFrom: TChoiceBox;
    FTo: TChoiceBox;
    procedure CopyClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  public
    constructor CreateFor(ADefaultFrom: Integer);
    function FromPart: Integer;
    function ToPart: Integer;
  end;

function MakeLabel(AOwner: TComponent; AParent: TWinControl; const AText: string; ALeft, ATop: Integer): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := AParent;
  Result.Caption := AText;
  Result.Font.Style := [fsBold];
  Result.SetBounds(ALeft, ATop, 150, 16);
end;

constructor TCopyDialog.CreateFor(ADefaultFrom: Integer);
var
  i: Integer;
  lButton: TGlassButton;
begin
  inherited CreateNew(nil);
  Caption := 'Copy part';
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := 420;
  ClientHeight := 224;
  Color := cPanelGrey;
  Font.Color := clWhite;

  with TLabel.Create(Self) do
  begin
    Parent := Self;
    SetBounds(16, 14, 388, 50);
    AutoSize := False;
    WordWrap := True;
    Caption := 'Copies the settings of one part to another part (or to all other parts): the instrument, ' +
      'level, pan, sends, tone, switches, pitch, LFO and scale tune. Not the receive channel.';
  end;

  MakeLabel(Self, Self, 'from part', 16, 80);
  FFrom := TChoiceBox.Create(Self);
  FFrom.Parent := Self;
  FFrom.SetBounds(16, 100, 150, 24);
  for i := 1 to 16 do
    FFrom.AddItem(IntToStr(i), i);
  FFrom.ItemIndex := ADefaultFrom - 1;

  MakeLabel(Self, Self, 'to', 240, 80);
  FTo := TChoiceBox.Create(Self);
  FTo.Parent := Self;
  FTo.SetBounds(240, 100, 164, 24);
  FTo.AddItem('all other parts', 0);
  for i := 1 to 16 do
    FTo.AddItem('part ' + IntToStr(i), i);
  FTo.ItemIndex := 0;

  with TLabel.Create(Self) do
  begin
    Parent := Self;
    SetBounds(16, 140, 388, 30);
    AutoSize := False;
    WordWrap := True;
    Caption := 'What is not known on screen yet is read from the MC-303 first (when connected).';
    Font.Size := 8;
  end;

  lButton := TGlassButton.Create(Self);
  lButton.Parent := Self;
  lButton.SetBounds(234, 182, 80, 30);
  lButton.Caption := 'Copy';
  lButton.OnClick := @CopyClick;
  lButton := TGlassButton.Create(Self);
  lButton.Parent := Self;
  lButton.SetBounds(324, 182, 80, 30);
  lButton.Caption := 'Cancel';
  lButton.OnClick := @CancelClick;
end;

function TCopyDialog.FromPart: Integer;
begin
  Result := FFrom.Tags[FFrom.ItemIndex];
end;

function TCopyDialog.ToPart: Integer;
begin
  Result := FTo.Tags[FTo.ItemIndex];
end;

procedure TCopyDialog.CopyClick(Sender: TObject);
begin
  if FromPart = ToPart then
  begin
    MessageDlg('Copy part', 'Choose a different part to copy to.', mtInformation, [mbOK], 0);
    Exit;
  end;
  ModalResult := mrOK;
end;

procedure TCopyDialog.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function AskCopyPart(ADefaultFrom: Integer; out AFromPart, ATo: Integer): Boolean;
var
  lDialog: TCopyDialog;
begin
  AFromPart := ADefaultFrom;
  ATo := 0;
  if (ADefaultFrom < 1) or (ADefaultFrom > 16) then ADefaultFrom := 1;
  lDialog := TCopyDialog.CreateFor(ADefaultFrom);
  try
    Result := lDialog.ShowModal = mrOK;
    if Result then
    begin
      AFromPart := lDialog.FromPart;
      ATo := lDialog.ToPart;
    end;
  finally
    lDialog.Free;
  end;
end;

end.
