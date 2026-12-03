unit uMc303Registry;

{$mode objfpc}{$H+}

{ Het register van het scherm: van elke knop, fader, schakelaar of display onthoudt het welke parameter
  en welk deel hij nu toont, en van elke waarde die we kennen een kopie. De pagina's (zie uMc303Page)
  bouwen hun knoppen met de bouwfuncties hieronder en delen dit ene register.

  Waarom een gedeeld register: dezelfde parameter kan op meer plaatsen staan (attack staat op de
  mixerpagina en op de LFO-pagina); een verandering gaat naar al die plaatsen. En knoppen kunnen van
  parameter of deel wisselen (LFO-pagina, drum-setup): Rebind. Een knop staat na het koppelen meteen
  goed door de kopie in FCache.

  Een "deel" is 0 voor een systeemparameter, 1..16 voor een part, en voor een drum-parameter de plek
  (0..255) uit Mc303DrumSlot.

  De bouwfuncties maken hun besturing met BuildOwner als eigenaar en BuildParent als ouder; een pagina
  zet die voor ze bouwt. De getallen op de displays zijn de ruwe waarden van de MC-303 (0..127). }

interface

uses
  Classes, SysUtils, Controls, StdCtrls, ExtCtrls, Graphics, uKnob, uKnobPaint, uSegDisplay,
  uLedSwitch, uFader, uChoiceBox, uMc303Sysex, uMc303Tones;

const
  cPanelGrey = $A4A0A0;              // het grijs van het oude programma (BGR)
  cAlertOrange = $0098FF;            // het oranje van de VSR-880 (clWarn, RGB $FF9800) voor wat aandacht vraagt (BGR)
  cToneRhythmTag = 100000;           // Tag van een ritmeset in de instrumentlijst: cToneRhythmTag + PC

type
  { Een knop, fader of schakelaar is veranderd: AId is de parameter, APart het deel, AValue de
    nieuwe waarde. }
  TMc303ParamEvent = procedure(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer) of object;

  { Het scherm wil de waarden van de parameters AFirst..ALast van deel APart van de MC-303 weten
    (ze liggen naast elkaar, dus een opvraging volstaat). }
  TMc303NeedEvent = procedure(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer) of object;

  { Het scherm wil de drum-instelling AId voor ACount opeenvolgende noten vanaf plek ASlot weten
    (de adressen van opeenvolgende noten liggen naast elkaar, dus een opvraging volstaat). }
  TMc303NeedRangeEvent = procedure(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer) of object;

  { De muis staat boven binding AIndex (het register houdt de plek bij), of is weg: AIndex is -1. }
  TMc303HoverEvent = procedure(Sender: TObject; AIndex: Integer) of object;

  TBinding = record
    Id: TMc303ParamId;
    Part: Integer;
    Knob: TKnob;
    Fader: TFader;
    Switch: TLedSwitch;
    Display: TSegDisplay;
    Box: TChoiceBox;                            // de naam van het instrument (Tone Number)
    Choice: TChoiceBox;                         // een keuze uit namen (bijvoorbeeld het ontvangstkanaal)
  end;

  TMc303Registry = class
  private
    FBind: array of TBinding;
    FCache: array[TMc303ParamId, 0..MC303_MAX_SLOT] of Integer;
    FKnown: array[TMc303ParamId, 0..MC303_MAX_SLOT] of Boolean;
    FBuildOwner: TComponent;
    FBuildParent: TWinControl;
    FOnUserChange: TMc303ParamEvent;
    FOnNeedData: TMc303NeedEvent;
    FOnNeedRange: TMc303NeedRangeEvent;
    FOnHover: TMc303HoverEvent;
    function GetBind(AIndex: Integer): TBinding;
    function GetCount: Integer;
    procedure KnobChange(Sender: TObject);
    procedure SwitchChange(Sender: TObject);
    procedure FaderChange(Sender: TObject);
    procedure ChoiceChange(Sender: TObject);
    procedure ControlEnter(Sender: TObject);
    procedure ControlLeave(Sender: TObject);
    procedure HookHover(AControl: TControl; AIndex: Integer);
    procedure ShowTone(ABox: TChoiceBox; APart, AValue: Integer);
  public
    constructor Create;

    { ---- bouwen ---- }
    { Waar de volgende bouwfuncties hun besturing neerzetten (eigenaar en ouder). }
    property BuildOwner: TComponent read FBuildOwner write FBuildOwner;
    property BuildParent: TWinControl read FBuildParent write FBuildParent;
    function AddLabel(ALeft, ATop, AWidth: Integer; const ACaption: string; ABold: Boolean = True;
      AAlignment: TAlignment = taCenter; ASize: Integer = 0): TLabel;
    { De opschriften van het oude programma, zoals op het apparaat: AddHead is wit op zwart (een kop
      boven een kolom of knop), AddTitle is zwart op wit (de titel van een groep). ASize 0 is de
      gewone letter; een kleine letter (7 of 8) krijgt een lagere balk. }
    function AddHead(ALeft, ATop, AWidth: Integer; const ACaption: string; ASize: Integer = 0;
      ABold: Boolean = True): TLabel;
    function AddTitle(ALeft, ATop, AWidth: Integer; const ACaption: string;
      AAlignment: TAlignment = taCenter; ASize: Integer = 0): TLabel;
    function NewBinding(AId: TMc303ParamId; APart: Integer; AKnob: TKnob; ASwitch: TLedSwitch;
      ADisplay: TSegDisplay): Integer;
    function CreateKnob(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight: Integer;
      AStyle: TKnobStyle; const ALabels: array of string): TKnob;
    function CreateFader(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight: Integer): TFader;
    function CreateSwitch(AId: TMc303ParamId; APart, ALeft, ATop: Integer): TLedSwitch;
    { De keuzebox met het instrument van een part (Tone Number): pijlen en een lijst per bank, met
      onderaan de ritmesets. Een keuze van de gebruiker roept AOnChange aan; Sender.Tag is de plek van
      de box in het register en Tags[ItemIndex] is de toonwaarde, of cToneRhythmTag + PC voor een
      ritmeset. }
    function CreateToneBox(APart, ALeft, ATop, AWidth, AHeight: Integer;
      AOnChange: TNotifyEvent): TChoiceBox;
    { Een keuzebox (uChoiceBox) voor een parameter met een paar waarden: ANames[i] is de waarde Min + i.
      ArrowSize is de breedte van de pijlknoppen. }
    function CreateChoice(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight, AArrowSize: Integer;
      const ANames: array of string): TChoiceBox;
    { Een kleine knop met een display ernaast en een kopje erboven, voor de kop van het scherm (de
      master-instellingen). Geeft de plek in het register. }
    function AddMaster(AId: TMc303ParamId; ALeft, ATop: Integer; const ACaption: string): Integer;
    { Een systeemparameter-knop met een kopje erboven (en bij een ronde knop een display eronder). }
    function AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
      const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
    { Een kleine knop met een kopje erboven en een display eronder. Geeft de plek in het register. }
    function AddDial(AId: TMc303ParamId; APart, ALeft, ATop: Integer;
      const ACaption: string): Integer;
    { Een cel van een tabel: een knop van ASize pixels met een smal display eronder, zonder kopje. Geeft
      de plek in het register. }
    function AddCell(AId: TMc303ParamId; APart, ALeft, ATop, ASize: Integer): Integer;

    { ---- waarden ---- }
    { De laatst bekende waarde (de standaardwaarde zolang we hem niet kennen). }
    function CachedValue(AId: TMc303ParamId; APart: Integer): Integer;
    { Is de waarde echt bekend (van de MC-303 gelezen of door de gebruiker gezet), of is het nog de
      standaardwaarde? }
    function IsKnown(AId: TMc303ParamId; APart: Integer): Boolean;
    { De naam van het instrument voor een toonwaarde; bij een ritmepart (Use For Rhythm Part is niet
      uit) de naam van de ritmeset. }
    function ToneCaption(APart, AValue: Integer): string;
    { Een waarde die van de MC-303 komt: onthouden en laten zien op alles wat erbij hoort, zonder
      OnUserChange. }
    procedure SetValue(AId: TMc303ParamId; APart, AValue: Integer);
    { Laat AValue zien op alles wat bij binding AIndex hoort, zonder dat het een verandering door
      de gebruiker lijkt. }
    procedure ShowOn(AIndex, AValue: Integer);
    { Laat binding AIndex een andere parameter of een ander deel tonen: bereik, hint en waarde. }
    procedure Rebind(AIndex: Integer; AId: TMc303ParamId; APart: Integer);
    { De gebruiker heeft binding AIndex veranderd: onthouden, op de andere plekken laten zien en
      OnUserChange melden. }
    procedure ApplyValue(AIndex, AValue: Integer);
    { De plek van het instrumentvakje van een part, of -1. }
    function FindBox(APart: Integer): Integer;

    { ---- vragen aan de MC-303 ---- }
    procedure NeedData(AFirst, ALast: TMc303ParamId; APart: Integer);
    procedure NeedRange(AId: TMc303ParamId; ASlot, ACount: Integer);

    property Count: Integer read GetCount;
    property Bind[AIndex: Integer]: TBinding read GetBind;
    property OnUserChange: TMc303ParamEvent read FOnUserChange write FOnUserChange;
    property OnNeedData: TMc303NeedEvent read FOnNeedData write FOnNeedData;
    property OnNeedRange: TMc303NeedRangeEvent read FOnNeedRange write FOnNeedRange;
    { De muis komt boven een knop, fader, schakelaar, display of instrumentvakje (of verlaat het). }
    property OnHover: TMc303HoverEvent read FOnHover write FOnHover;
  end;

implementation

type
  TControlCrack = class(TControl);               // OnMouseEnter en OnMouseLeave zijn beschermd

{ Het aantal cijfers van het display van een parameter: drie voor 0..127, meer voor een groter bereik
  (de Master Tune loopt tot 2024). }
function DigitsFor(AId: TMc303ParamId): Integer;
begin
  if (AId >= mpVoiceReserve10) and (AId <= mpVoiceReserve16) then
    Exit(2);                                     // 0..28: twee cijfers houden de 16 kolommen los
  Result := Length(IntToStr(Mc303Params[AId].Max));
  if Result < 3 then
    Result := 3;
end;

constructor TMc303Registry.Create;
var
  lId: TMc303ParamId;
  lPart: Integer;
begin
  inherited Create;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    for lPart := 0 to MC303_MAX_SLOT do
      FCache[lId, lPart] := Mc303Params[lId].Default;
  // zolang het kanaal niet gelezen is: in sound module-modus ontvangt part n op kanaal n
  // (nog niet op een echte MC-303 gecontroleerd)
  for lPart := 1 to MC303_PARTS do
    FCache[mpRxChannel, lPart] := lPart - 1;
end;

function TMc303Registry.GetBind(AIndex: Integer): TBinding;
begin
  Result := FBind[AIndex];
end;

function TMc303Registry.GetCount: Integer;
begin
  Result := Length(FBind);
end;

{ ---- bouwen ---- }

function TMc303Registry.AddLabel(ALeft, ATop, AWidth: Integer; const ACaption: string; ABold: Boolean;
  AAlignment: TAlignment; ASize: Integer): TLabel;
begin
  Result := TLabel.Create(FBuildOwner);
  Result.Parent := FBuildParent;
  Result.AutoSize := False;
  Result.Alignment := AAlignment;
  Result.Caption := ACaption;
  Result.Font.Color := clWhite;
  if ABold then
    Result.Font.Style := [fsBold];
  if ASize > 0 then
    Result.Font.Size := ASize;
  Result.SetBounds(ALeft, ATop, AWidth, 16);
end;

{ Een opschrift als balk: het label krijgt een eigen kleur (en is dus niet meer doorzichtig). }
function TMc303Registry.AddHead(ALeft, ATop, AWidth: Integer; const ACaption: string; ASize: Integer;
  ABold: Boolean): TLabel;
begin
  Result := AddLabel(ALeft, ATop, AWidth, ACaption, ABold, taCenter, ASize);
  Result.Transparent := False;
  Result.Color := clBlack;
  Result.Font.Color := clWhite;
  Result.Font.Quality := fqAntialiased;          // geen ClearType: wit op zwart krijgt dan oranje en blauwe randjes
  Result.Layout := tlCenter;
  if (ASize > 0) and (ASize <= 8) then
    Result.Height := 14;
end;

function TMc303Registry.AddTitle(ALeft, ATop, AWidth: Integer; const ACaption: string;
  AAlignment: TAlignment; ASize: Integer): TLabel;
begin
  Result := AddLabel(ALeft, ATop, AWidth, ACaption, True, AAlignment, ASize);
  Result.Transparent := False;
  Result.Color := clWhite;
  Result.Font.Color := clBlack;
  Result.Font.Quality := fqAntialiased;
  Result.Layout := tlCenter;
end;

function TMc303Registry.NewBinding(AId: TMc303ParamId; APart: Integer; AKnob: TKnob;
  ASwitch: TLedSwitch; ADisplay: TSegDisplay): Integer;
begin
  Result := Length(FBind);
  SetLength(FBind, Result + 1);
  FBind[Result].Id := AId;
  FBind[Result].Part := APart;
  FBind[Result].Knob := AKnob;
  FBind[Result].Switch := ASwitch;
  FBind[Result].Display := ADisplay;
  if AKnob <> nil then AKnob.Tag := Result;
  if ASwitch <> nil then ASwitch.Tag := Result;
end;

function TMc303Registry.CreateKnob(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight: Integer;
  AStyle: TKnobStyle; const ALabels: array of string): TKnob;
var
  i: Integer;
begin
  Result := TKnob.Create(FBuildOwner);
  Result.Parent := FBuildParent;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.Style := AStyle;
  with Mc303Params[AId] do
    Result.SetRange(Min, Max, Default);
  for i := 0 to High(ALabels) do
    Result.Labels.Add(ALabels[i]);
  Result.Hint := Mc303Params[AId].Name;
  Result.SetValueSilent(CachedValue(AId, APart));
  NewBinding(AId, APart, Result, nil, nil);
  HookHover(Result, Result.Tag);
  Result.OnChange := @KnobChange;
end;

function TMc303Registry.CreateFader(AId: TMc303ParamId; APart, ALeft, ATop, AWidth,
  AHeight: Integer): TFader;
var
  lIndex: Integer;
begin
  Result := TFader.Create(FBuildOwner);
  Result.Parent := FBuildParent;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  with Mc303Params[AId] do
    Result.SetRange(Min, Max, Default);
  Result.Hint := Mc303Params[AId].Name;
  Result.SetValueSilent(CachedValue(AId, APart));
  lIndex := NewBinding(AId, APart, nil, nil, nil);
  FBind[lIndex].Fader := Result;
  Result.Tag := lIndex;
  HookHover(Result, lIndex);
  Result.OnChange := @FaderChange;
end;

function TMc303Registry.CreateSwitch(AId: TMc303ParamId; APart, ALeft, ATop: Integer): TLedSwitch;
begin
  Result := TLedSwitch.Create(FBuildOwner);
  Result.Parent := FBuildParent;
  Result.SetBounds(ALeft, ATop, 16, 11);
  Result.Hint := Mc303Params[AId].Name;
  Result.SetCheckedSilent(CachedValue(AId, APart) <> 0);
  NewBinding(AId, APart, nil, Result, nil);
  HookHover(Result, Result.Tag);
  Result.OnChange := @SwitchChange;
end;

function TMc303Registry.CreateToneBox(APart, ALeft, ATop, AWidth, AHeight: Integer;
  AOnChange: TNotifyEvent): TChoiceBox;
var
  lIndex, lBank, i: Integer;
begin
  Result := TChoiceBox.Create(FBuildOwner);
  Result.Parent := FBuildParent;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.Font.Size := 8;
  // per bank een kopje met zijn tonen, en onderaan de ritmesets
  for lBank := 1 to MC303_BANKS do
  begin
    Result.AddHeader(Format('%.2d  %s', [lBank, Mc303BankName[lBank]]));
    for i := Low(Mc303Tones) to High(Mc303Tones) do
      if Mc303Tones[i].Bank = lBank then
        Result.AddItem(Mc303Tones[i].Name, Mc303ToneValue(Mc303Tones[i].Cc0, Mc303Tones[i].Pc));
  end;
  Result.AddHeader('Rhythm sets (for a rhythm part)');
  for i := Low(Mc303RhythmSets) to High(Mc303RhythmSets) do
    Result.AddItem(Mc303RhythmSets[i].Name, cToneRhythmTag + Mc303RhythmSets[i].Pc);
  Result.Hint := 'Choose the instrument';
  lIndex := NewBinding(mpToneNumber, APart, nil, nil, nil);
  FBind[lIndex].Box := Result;
  Result.Tag := lIndex;
  HookHover(Result, lIndex);
  Result.OnChange := AOnChange;
  ShowTone(Result, APart, CachedValue(mpToneNumber, APart));
end;

function TMc303Registry.CreateChoice(AId: TMc303ParamId; APart, ALeft, ATop, AWidth, AHeight,
  AArrowSize: Integer; const ANames: array of string): TChoiceBox;
var
  lIndex, i: Integer;
begin
  Result := TChoiceBox.Create(FBuildOwner);
  Result.Parent := FBuildParent;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  Result.Font.Size := 8;
  Result.ArrowSize := AArrowSize;
  for i := 0 to High(ANames) do
    Result.AddItem(ANames[i], Mc303Params[AId].Min + i);
  Result.Hint := Mc303Params[AId].Name;
  lIndex := NewBinding(AId, APart, nil, nil, nil);
  FBind[lIndex].Choice := Result;
  Result.Tag := lIndex;
  HookHover(Result, lIndex);
  Result.OnChange := @ChoiceChange;
  ShowOn(lIndex, CachedValue(AId, APart));
end;

function TMc303Registry.AddMaster(AId: TMc303ParamId; ALeft, ATop: Integer;
  const ACaption: string): Integer;
const
  cDial = 26;
var
  lKnob: TKnob;
  lDisplay: TSegDisplay;
begin
  lKnob := CreateKnob(AId, 0, ALeft, ATop, cDial, cDial, ksDial, []);
  Result := lKnob.Tag;
  lDisplay := TSegDisplay.Create(FBuildOwner);
  lDisplay.Parent := FBuildParent;
  lDisplay.Digits := DigitsFor(AId);
  lDisplay.SetBounds(ALeft + cDial + 4, ATop + (cDial - 16) div 2, lDisplay.Width, 16);
  AddHead(ALeft, ATop - 16, cDial + 4 + lDisplay.Width, ACaption, 8);   // het kopje boven knop en display
  lDisplay.Value := lKnob.Value;
  FBind[Result].Display := lDisplay;
  HookHover(lDisplay, Result);
end;

function TMc303Registry.AddKnob(AId: TMc303ParamId; ALeft, ATop: Integer; AStyle: TKnobStyle;
  const ACaption: string; const ALabels: array of string; AWidth, AHeight: Integer): TKnob;
var
  lDisplay: TSegDisplay;
begin
  Result := CreateKnob(AId, 0, ALeft, ATop, AWidth, AHeight, AStyle, ALabels);
  AddHead(ALeft, ATop - 18, AWidth, ACaption);
  if AStyle = ksDial then
  begin
    // de waarde op een LED-display onder de knop (drie cijfers, zoals de 0-127 van de MC-303)
    lDisplay := TSegDisplay.Create(FBuildOwner);
    lDisplay.Parent := FBuildParent;
    lDisplay.Digits := DigitsFor(AId);
    lDisplay.Left := ALeft + (AWidth - lDisplay.Width) div 2;
    lDisplay.Top := ATop + AHeight + 4;
    lDisplay.Value := Result.Value;
    FBind[Result.Tag].Display := lDisplay;
    HookHover(lDisplay, Result.Tag);
  end;
end;

function TMc303Registry.AddDial(AId: TMc303ParamId; APart, ALeft, ATop: Integer;
  const ACaption: string): Integer;
const
  cDial = 30;
  cCell = 64;
var
  lKnob: TKnob;
  lDisplay: TSegDisplay;
begin
  AddHead(ALeft - (cCell - cDial) div 2, ATop - 18, cCell, ACaption, 8);
  lKnob := CreateKnob(AId, APart, ALeft, ATop, cDial, cDial, ksDial, []);
  Result := lKnob.Tag;
  lDisplay := TSegDisplay.Create(FBuildOwner);
  lDisplay.Parent := FBuildParent;
  lDisplay.Digits := DigitsFor(AId);
  lDisplay.SetBounds(ALeft + (cDial - lDisplay.Width) div 2, ATop + cDial + 3, lDisplay.Width, 16);
  lDisplay.Value := lKnob.Value;
  FBind[Result].Display := lDisplay;
  HookHover(lDisplay, Result);
end;

function TMc303Registry.AddCell(AId: TMc303ParamId; APart, ALeft, ATop, ASize: Integer): Integer;
var
  lKnob: TKnob;
  lDisplay: TSegDisplay;
begin
  lKnob := CreateKnob(AId, APart, ALeft, ATop, ASize, ASize, ksDial, []);
  Result := lKnob.Tag;
  lDisplay := TSegDisplay.Create(FBuildOwner);
  lDisplay.Parent := FBuildParent;
  lDisplay.Digits := DigitsFor(AId);
  lDisplay.SetBounds(ALeft + (ASize - lDisplay.Width) div 2, ATop + ASize + 2, lDisplay.Width, 14);
  lDisplay.Value := lKnob.Value;
  FBind[Result].Display := lDisplay;
  HookHover(lDisplay, Result);
end;

{ ---- waarden ---- }

function TMc303Registry.IsKnown(AId: TMc303ParamId; APart: Integer): Boolean;
begin
  Result := (APart >= 0) and (APart <= MC303_MAX_SLOT) and FKnown[AId, APart];
end;

function TMc303Registry.CachedValue(AId: TMc303ParamId; APart: Integer): Integer;
begin
  Result := FCache[AId, APart];                 // staat standaard op de standaardwaarde
end;

{ Zet het instrument in de box en kiest het bijbehorende item, zodat de pijlen vanaf daar stappen.
  Een waarde die niet in de lijst staat komt als tekst in de box. }
procedure TMc303Registry.ShowTone(ABox: TChoiceBox; APart, AValue: Integer);
var
  lIndex: Integer;
begin
  if CachedValue(mpUseForRhythm, APart) <> 0 then
    lIndex := ABox.IndexOfTag(cToneRhythmTag + Mc303TonePc(AValue))
  else
    lIndex := ABox.IndexOfTag(AValue);
  if lIndex >= 0 then
    ABox.ItemIndex := lIndex
  else
    ABox.Text := ToneCaption(APart, AValue);
end;

function TMc303Registry.ToneCaption(APart, AValue: Integer): string;
begin
  Result := Mc303ToneText(AValue, CachedValue(mpUseForRhythm, APart) <> 0);
end;

procedure TMc303Registry.ShowOn(AIndex, AValue: Integer);
begin
  with FBind[AIndex] do
  begin
    if Switch <> nil then
      Switch.SetCheckedSilent(AValue <> 0);
    if Box <> nil then
      ShowTone(Box, Part, AValue);
    if Choice <> nil then
    begin
      if Choice.IndexOfTag(AValue) >= 0 then
        Choice.ItemIndex := Choice.IndexOfTag(AValue)
      else
        Choice.Text := IntToStr(AValue);
    end;
    if Fader <> nil then
      Fader.SetValueSilent(AValue);
    if Knob <> nil then
    begin
      Knob.SetValueSilent(AValue);
      if Display <> nil then
        Display.Value := Knob.Value;
    end;
  end;
end;

procedure TMc303Registry.Rebind(AIndex: Integer; AId: TMc303ParamId; APart: Integer);
begin
  FBind[AIndex].Id := AId;
  FBind[AIndex].Part := APart;
  if FBind[AIndex].Knob <> nil then
  begin
    with Mc303Params[AId] do
      FBind[AIndex].Knob.SetRange(Min, Max, Default);
    FBind[AIndex].Knob.Hint := Mc303Params[AId].Name;
  end;
  ShowOn(AIndex, CachedValue(AId, APart));
end;

procedure TMc303Registry.SetValue(AId: TMc303ParamId; APart, AValue: Integer);
var
  i: Integer;
begin
  if (APart < 0) or (APart > MC303_MAX_SLOT) then Exit;
  FCache[AId, APart] := AValue;
  FKnown[AId, APart] := True;
  for i := 0 to High(FBind) do
    if (FBind[i].Id = AId) and (FBind[i].Part = APart) then
      ShowOn(i, AValue);
end;

procedure TMc303Registry.ApplyValue(AIndex, AValue: Integer);
var
  i: Integer;
  lId: TMc303ParamId;
  lPart: Integer;
begin
  lId := FBind[AIndex].Id;
  lPart := FBind[AIndex].Part;
  FCache[lId, lPart] := AValue;
  FKnown[lId, lPart] := True;
  // dezelfde parameter op een andere plek (attack op de mixer- en op de LFO-pagina)
  for i := 0 to High(FBind) do
    if (i <> AIndex) and (FBind[i].Id = lId) and (FBind[i].Part = lPart) then
      ShowOn(i, AValue);
  if FBind[AIndex].Display <> nil then
    FBind[AIndex].Display.Value := AValue;
  if Assigned(FOnUserChange) then
    FOnUserChange(Self, lId, lPart, AValue);
end;

function TMc303Registry.FindBox(APart: Integer): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FBind) do
    if (FBind[i].Box <> nil) and (FBind[i].Part = APart) then
      Exit(i);
  Result := -1;
end;

procedure TMc303Registry.KnobChange(Sender: TObject);
begin
  ApplyValue((Sender as TKnob).Tag, (Sender as TKnob).Value);
end;

procedure TMc303Registry.SwitchChange(Sender: TObject);
begin
  ApplyValue((Sender as TLedSwitch).Tag, Ord((Sender as TLedSwitch).Checked));
end;

procedure TMc303Registry.FaderChange(Sender: TObject);
begin
  ApplyValue((Sender as TFader).Tag, (Sender as TFader).Value);
end;

procedure TMc303Registry.ChoiceChange(Sender: TObject);
var
  lBox: TChoiceBox;
begin
  lBox := Sender as TChoiceBox;
  if lBox.ItemIndex >= 0 then
    ApplyValue(lBox.Tag, lBox.Tags[lBox.ItemIndex]);
end;

{ ---- de muis erboven ---- }

procedure TMc303Registry.HookHover(AControl: TControl; AIndex: Integer);
begin
  AControl.Tag := AIndex;                       // een display krijgt hier zijn plek
  TControlCrack(AControl).OnMouseEnter := @ControlEnter;
  TControlCrack(AControl).OnMouseLeave := @ControlLeave;
end;

procedure TMc303Registry.ControlEnter(Sender: TObject);
begin
  if Assigned(FOnHover) then
    FOnHover(Self, (Sender as TControl).Tag);
end;

procedure TMc303Registry.ControlLeave(Sender: TObject);
begin
  if Assigned(FOnHover) then
    FOnHover(Self, -1);
end;

{ ---- vragen aan de MC-303 ---- }

procedure TMc303Registry.NeedData(AFirst, ALast: TMc303ParamId; APart: Integer);
begin
  if Assigned(FOnNeedData) then
    FOnNeedData(Self, AFirst, ALast, APart);
end;

procedure TMc303Registry.NeedRange(AId: TMc303ParamId; ASlot, ACount: Integer);
begin
  if Assigned(FOnNeedRange) then
    FOnNeedRange(Self, AId, ASlot, ACount);
end;

end.
