unit uMc303Frame;

{$mode objfpc}{$H+}

{ Het scherm van de MC-303-editor als frame, zodat dezelfde editor standalone in een eigen venster
  kan staan en als paneel in de VSR-880. Het frame opent zelf geen MIDI-poorten: wie het host
  luistert naar OnParamChange en stuurt het bericht, antwoordt op OnNeedData en OnNeedRange met een
  opvraging, en meldt waarden van de MC-303 terug met SetParam.

  Dit is alleen de schil: de kop (titel, een display met de laatst gewijzigde waarde en de keuzeknop
  voor de pagina) en het doorgeven van berichten. De pagina's zijn eigen frames in eigen units, die
  van TMc303Page erven en het gedeelde register (uMc303Registry) gebruiken:
    sys-effects     uMc303PageEffects   delay/reverb en flanger/chorus (systeemparameters);
    mixer setup 1   uMc303PageMixer1    per part: aan/uit, instrument, level, pan, TVF, envelope,
                                        vibrato en de sends naar chorus en reverb;
    mixer setup 2   uMc303PageMixer2    per part: velocity, toetsbereik, controllernummers, pitch,
                                        ritme, assign en de ontvangstschakelaars;
    LFO/ADSR        uMc303PageLfo       een part tegelijk: golfvorm, tabel van 6 bronnen x 11 waarden, envelope;
    drum setup      uMc303PageDrum      per kaart en per noot de drum-instellingen;
    patterns        uMc303PagePatterns  naslag: preset patterns, phrases en arpeggio-stijlen (geen MIDI);
    scale tuning    uMc303PageScale     per part de 12 noten (C t/m B) fijn stemmen, met drie voorbeeldstemmingen.
  Het MIDI-paneel (MIDI SETUP) is geen pagina maar zweeft, zoals bij de VSR-880, midden boven de
  pagina's: de knop "MIDI setup" (op de plek van een tabblad, oranje zolang er iets niet klopt) of
  ShowMidiPage opent het, de X sluit het. De regels levert de host (SetMidiChecks, zie RolandWatchChecks
  in uRolandWatch); een klik op een regel gaat naar OnMidiCheckClick.
  Een host kan ook alleen de pagina's laden die hij wil: maak ze met TXxxPage.Create, zet Parent en roep
  Setup met een TMc303Registry aan.

  De delen heten hier 1..16 en zijn de MIDI-kanalen van de sound module-modus. De getallen op de
  displays zijn de ruwe waarden van de MC-303 (0..127), nog niet omgerekend naar cent, Hz of procenten:
  die omrekening moet nog op de echte MC-303 worden gemeten. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, uGlassButton, uKnob, uKnobPaint, uSegDisplay,
  uMc303Sysex, uMc303Tones, uMc303Registry, uMc303Page, uMc303PageEffects, uMc303PageMixer1,
  uMc303PageMixer2, uMc303PageLfo, uMc303PageDrum, uMc303PagePatterns, uMc303PageScale, uRolandMidiCheck, uRolandMidiView, uScaler, uMc303Settings;

const
  MC303_MIDI_PAGE = 5;                 // de plek van "MIDI setup" op de paginaknop: het MIDI-paneel
  MC303_MIDI_OK_TEXT = 'ALL SETTINGS OK - YOU CAN CLOSE THIS SCREEN';
  MC303_MIDI_NOT_OK_TEXT = 'THE MC-303 CANNOT BE CONTROLLED YET';

type
  TMc303Frame = class(TFrame)
    lblTitle: TLabel;
  private
    FRegistry: TMc303Registry;
    FHeader: TPanel;
    FPages: array[0..7] of TMc303Page;           // plek 5 (MIDI setup) is leeg: dat is het MIDI-paneel
    FChecks: TRolandMidiView;                    // het MIDI-paneel, zwevend boven de pagina's
    FCurrentPage: Integer;
    FScaler: TScaler;
    FScale: Integer;
    FOnMidiCheckClick: TMidiCheckClickEvent;
    FPinnedName: string;                         // wat de kop toont als de muis nergens boven staat
    FPinnedValue: Integer;
    FMixer1: TMixer1Page;
    FPageKnob: TKnob;
    FTabs: array[0..7] of TGlassButton;          // dezelfde keuze als de paginaknop, als tabbladen
    FValueName: TLabel;
    FValueDisplay: TSegDisplay;
    FOnParamChange: TMc303ParamEvent;
    FOnNeedData: TMc303NeedEvent;
    FOnNeedRange: TMc303NeedRangeEvent;
    procedure BuildHeader;
    procedure BuildTabs;
    procedure TabClick(Sender: TObject);
    procedure AddPage(AIndex: Integer; APage: TMc303Page);
    procedure PageChange(Sender: TObject);
    procedure MidiCheckClick(Sender: TObject; AIndex: Integer);
    procedure MidiClose(Sender: TObject);
    procedure PlaceChecks;
    function GetMidiVisible: Boolean;
    procedure HoverChange(Sender: TObject; AIndex: Integer);
    procedure ShowValue(AId: TMc303ParamId; APart, AValue: Integer; APin: Boolean);
    procedure UserChange(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer);
    procedure NeedData(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer);
    procedure NeedRange(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Zet een waarde die van de MC-303 komt, zonder OnParamChange (anders stuurt de editor hem
      terug). APart is 0 voor een systeemparameter, 1..16 voor een part en de plek uit
      Mc303DrumSlot voor een drum-parameter. }
    procedure SetParam(AId: TMc303ParamId; APart, AValue: Integer);
    { Vraagt (via OnNeedData en OnNeedRange) de waarden die nu in beeld zijn en die niet bij het
      verbinden al zijn opgevraagd. Roep dit aan nadat er verbonden is. }
    procedure RequestVisible;
    { Kiest een instrument voor een part: AValue is CC#00 * 128 + (PC - 1), zie uMc303Tones. Dit is
      wat het keuzemenu doet; het zet de naam in het vakje en meldt het via OnParamChange. }
    procedure SelectTone(APart, AValue: Integer);
    { De regels van het MIDI-paneel (zie RolandWatchChecks); de host maakt ze uit de stand van zijn
      verbinding en roept dit aan als er iets veranderd is. Zelfde regels = niets opnieuw tekenen. }
    procedure SetMidiChecks(const AChecks: TMidiChecks);
    { Alle waarden die het scherm kent (van de MC-303 gelezen of door de gebruiker gezet) als regels van
      een instellingenbestand (zie uMc303Settings), de kop eerst. De pagina's die nog niet geopend zijn
      hebben hun waarden nog niet gelezen en staan er dus niet bij. }
    procedure SaveSettings(AList: TStrings);
    { Past een instellingenbestand toe: elke geldige regel komt op het scherm en wordt aan de host gemeld
      (OnParamChange), die hem naar de MC-303 stuurt. Geeft het aantal toegepaste waarden, of -1 als de kop
      niet klopt; ASkipped is het aantal ongeldige regels. }
    function LoadSettings(AList: TStrings; out ASkipped: Integer): Integer;
    { Kopieert de instellingen van part AFrom naar part ATo (1..16): alle part-parameters die het scherm kent
      (van de MC-303 gelezen of door de gebruiker gezet), behalve het ontvangstkanaal, anders ontvangen
      twee parts hetzelfde kanaal. Elke waarde komt op het scherm en wordt aan de host gemeld
      (OnParamChange). Geeft het aantal gekopieerde waarden, of -1 als de parts niet geldig of gelijk zijn;
      ASkipped is het aantal waarden dat het scherm niet kent (die zijn niet gekopieerd). }
    function CopyPart(AFrom, ATo: Integer; out ASkipped: Integer): Integer;
    { De laatst bekende waarde van een parameter (de standaardwaarde zolang hij niet gelezen is). }
    function ParamValue(AId: TMc303ParamId; APart: Integer): Integer;
    { Vraagt (via OnNeedData) alle part-parameters van deel APart op, zodat ze bekend zijn voor CopyPart. }
    procedure RequestPart(APart: Integer);
    { Toont het MIDI-paneel (bijvoorbeeld bij het starten zolang er niet verbonden is). }
    procedure ShowMidiPage;
    { Het MIDI-paneel is open (de host bewaakt de verbinding dan). }
    property MidiVisible: Boolean read GetMidiVisible;
    { Het MIDI-paneel zelf. }
    property MidiView: TRolandMidiView read FChecks;
    { Schaalt het hele scherm naar een percentage van het ontwerp (100 = 900 x 554 pixels). De host
      zet daarna zijn paneel of venster op ScaledWidth x ScaledHeight. }
    procedure SetScale(APercent: Integer);
    function ScaledWidth: Integer;
    function ScaledHeight: Integer;
    property Scale: Integer read FScale;
    { Een klik op een regel van het MIDI-paneel: poort kiezen of de test herhalen. }
    property OnMidiCheckClick: TMidiCheckClickEvent read FOnMidiCheckClick write FOnMidiCheckClick;
    property OnParamChange: TMc303ParamEvent read FOnParamChange write FOnParamChange;
    property OnNeedData: TMc303NeedEvent read FOnNeedData write FOnNeedData;
    property OnNeedRange: TMc303NeedRangeEvent read FOnNeedRange write FOnNeedRange;
  end;

implementation

{$R *.lfm}

constructor TMc303Frame.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := cPanelGrey;
  ShowHint := True;
  FRegistry := TMc303Registry.Create;
  FRegistry.OnUserChange := @UserChange;
  FRegistry.OnNeedData := @NeedData;
  FRegistry.OnNeedRange := @NeedRange;
  FRegistry.OnHover := @HoverChange;
  BuildHeader;
  FMixer1 := TMixer1Page.Create(Self);
  AddPage(0, TEffectsPage.Create(Self));
  AddPage(1, FMixer1);
  AddPage(2, TMixer2Page.Create(Self));
  AddPage(3, TLfoPage.Create(Self));
  AddPage(4, TDrumPage.Create(Self));
  AddPage(6, TPatternsPage.Create(Self));
  AddPage(7, TScalePage.Create(Self));
  // het MIDI-paneel, als laatste gemaakt zodat het boven de pagina's ligt
  FChecks := TRolandMidiView.Create(Self);
  FChecks.Parent := Self;
  FChecks.Title := 'MIDI SETUP';
  FChecks.OkText := MC303_MIDI_OK_TEXT;
  FChecks.NotOkText := MC303_MIDI_NOT_OK_TEXT;
  FChecks.OnCheckClick := @MidiCheckClick;
  FChecks.OnClose := @MidiClose;
  FChecks.Visible := False;
  FScale := 100;
  PageChange(nil);
end;

destructor TMc303Frame.Destroy;
begin
  inherited Destroy;                            // eerst de besturingen, dan het register
  FScaler.Free;
  FRegistry.Free;
end;

procedure TMc303Frame.AddPage(AIndex: Integer; APage: TMc303Page);
begin
  FPages[AIndex] := APage;
  APage.Parent := Self;
  APage.Align := alClient;
  APage.Setup(FRegistry);
  APage.Visible := False;
end;

{ ---- de kop ---- }

procedure TMc303Frame.BuildHeader;
begin
  FHeader := TPanel.Create(Self);
  FHeader.Parent := Self;
  FHeader.Align := alTop;
  FHeader.Height := 84;
  FHeader.BevelOuter := bvNone;
  FHeader.ParentColor := False;
  FHeader.Color := cPanelGrey;
  FRegistry.BuildOwner := Self;
  FRegistry.BuildParent := FHeader;

  lblTitle.Parent := FHeader;
  lblTitle.Font.Color := clWhite;
  lblTitle.SetBounds(16, 32, 200, 16);

  // de master-instellingen (systeemparameters), op elke pagina in beeld
  FRegistry.AddMaster(mpMasterVolume, 150, 52, 'master');
  FRegistry.AddMaster(mpMasterPan, 224, 52, 'pan');
  FRegistry.AddMaster(mpMasterKeyShift, 298, 52, 'key shift');

  FRegistry.AddHead(386, 32, 70, 'value');
  FValueName := FRegistry.AddLabel(466, 34, 180, '', False, taLeftJustify);
  FValueDisplay := TSegDisplay.Create(Self);
  FValueDisplay.Parent := FHeader;
  FValueDisplay.Digits := 3;
  FValueDisplay.SetBounds(386, 50, 70, 30);

  // de keuzeknop voor de pagina, rechtsboven zoals in het oude programma
  FPageKnob := TKnob.Create(Self);
  FPageKnob.Parent := FHeader;
  FPageKnob.SetBounds(644, 2, 246, 80);
  FPageKnob.Style := ksSelector;
  FPageKnob.SetRange(0, 7, 0);
  FPageKnob.SetValueSilent(0);                 // SetRange houdt de oude waarde aan: begin vooraan
  FPageKnob.Labels.Add('sys-effects');
  FPageKnob.Labels.Add('mixer setup 1');
  FPageKnob.Labels.Add('mixer setup 2');
  FPageKnob.Labels.Add('LFO/ADSR');
  FPageKnob.Labels.Add('drum setup');
  FPageKnob.Labels.Add('MIDI setup');
  FPageKnob.Labels.Add('patterns');
  FPageKnob.Labels.Add('scale tune');
  FPageKnob.OnChange := @PageChange;
  BuildTabs;
end;

{ De tabbladen bovenin de kop: dezelfde pagina's als de paginaknop, maar met een klik te kiezen. De knop
  en de tabbladen volgen elkaar (PageChange). }
procedure TMc303Frame.BuildTabs;
var
  i: Integer;
begin
  for i := Low(FTabs) to High(FTabs) do
  begin
    FTabs[i] := TGlassButton.Create(Self);
    FTabs[i].Parent := FHeader;
    FTabs[i].SetBounds(16 + i * 78, 2, 76, 30);
    FTabs[i].GroupIndex := 77;
    FTabs[i].AllowAllUp := False;
    FTabs[i].Caption := FPageKnob.Labels[i];
    FTabs[i].Tag := i;
    FTabs[i].Down := (i = 0);
    FTabs[i].OnClick := @TabClick;
  end;
  FTabs[5].GroupIndex := 0;                    // geen tabblad maar een knop: opent het MIDI-paneel
  FTabs[5].Tint := cAlertOrange;               // tot de host meldt dat alles klopt (SetMidiChecks)
end;

procedure TMc303Frame.TabClick(Sender: TObject);
begin
  if (Sender as TGlassButton).Tag = MC303_MIDI_PAGE then
    ShowMidiPage
  else
    FPageKnob.Value := (Sender as TGlassButton).Tag;     // meldt PageChange via OnChange
end;

procedure TMc303Frame.PageChange(Sender: TObject);
var
  i: Integer;
begin
  // de knop op "MIDI setup": het paneel openen en op de vorige pagina blijven
  if FPageKnob.Value = MC303_MIDI_PAGE then
  begin
    FPageKnob.SetValueSilent(FCurrentPage);
    ShowMidiPage;
    Exit;
  end;
  FCurrentPage := FPageKnob.Value;
  // de pagina bouwt zo nodig (de drum-setup) en vraagt wat in beeld komt
  if Sender <> nil then
    FPages[FCurrentPage].Activate;
  for i := Low(FPages) to High(FPages) do
    if FPages[i] <> nil then
      FPages[i].Visible := (i = FCurrentPage);
  if FTabs[FCurrentPage] <> nil then
    FTabs[FCurrentPage].Down := True;
end;

procedure TMc303Frame.RequestVisible;
begin
  FPages[FCurrentPage].RequestData;
end;

{ ---- instellingen opslaan en laden ---- }

procedure TMc303Frame.SaveSettings(AList: TStrings);
var
  lId: TMc303ParamId;
  lPart: Integer;
begin
  AList.Clear;
  AList.Add(MC303_SETTINGS_HEADER);
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    case Mc303Params[lId].Scope of
      msSystem:
        if FRegistry.IsKnown(lId, 0) then
          AList.Add(Mc303SettingsLine(lId, 0, FRegistry.CachedValue(lId, 0)));
      msPart:
        for lPart := 1 to MC303_PARTS do
          if FRegistry.IsKnown(lId, lPart) then
            AList.Add(Mc303SettingsLine(lId, lPart, FRegistry.CachedValue(lId, lPart)));
      msDrum:
        for lPart := 0 to MC303_MAX_SLOT do
          if FRegistry.IsKnown(lId, lPart) then
            AList.Add(Mc303SettingsLine(lId, lPart, FRegistry.CachedValue(lId, lPart)));
    end;
end;

function TMc303Frame.CopyPart(AFrom, ATo: Integer; out ASkipped: Integer): Integer;
var
  lId: TMc303ParamId;
  lValue: Integer;
begin
  Result := -1;
  ASkipped := 0;
  if (AFrom < 1) or (AFrom > MC303_PARTS) or (ATo < 1) or (ATo > MC303_PARTS) or (AFrom = ATo) then Exit;
  Result := 0;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    if (Mc303Params[lId].Scope = msPart) and (lId <> mpRxChannel) then
    begin
      if FRegistry.IsKnown(lId, AFrom) then
      begin
        lValue := FRegistry.CachedValue(lId, AFrom);
        SetParam(lId, ATo, lValue);
        if Assigned(FOnParamChange) then
          FOnParamChange(Self, lId, ATo, lValue);
        Inc(Result);
      end
      else
        Inc(ASkipped);
    end;
end;

function TMc303Frame.ParamValue(AId: TMc303ParamId; APart: Integer): Integer;
begin
  Result := FRegistry.CachedValue(AId, APart);
end;

procedure TMc303Frame.RequestPart(APart: Integer);
var
  lSource: TMc303Source;
begin
  if (APart < 1) or (APart > MC303_PARTS) then Exit;
  FRegistry.NeedData(mpToneNumber, mpRxNoteMessage, APart);       // instrument, kanaal, rx. note
  FRegistry.NeedData(mpPartLevel, mpReverbSend, APart);
  FRegistry.NeedData(mpToneVibratoRate, mpToneVibratoDelay, APart);
  FRegistry.NeedData(mpRxPitchBend, mpRxBankSelect, APart);      // 1x 03 t/m 1x 23
  FRegistry.NeedData(mpLfoWaveform, mpLfoWaveform, APart);
  FRegistry.NeedData(mpScaleTuningC, mpScaleTuningB, APart);
  for lSource := Low(TMc303Source) to High(TMc303Source) do
    FRegistry.NeedData(Mc303CtlParam(lSource, ctlPitch), Mc303CtlParam(lSource, ctlLfo2Tva), APart);
end;

function TMc303Frame.LoadSettings(AList: TStrings; out ASkipped: Integer): Integer;
var
  i, lPart, lValue: Integer;
  lId: TMc303ParamId;
begin
  Result := -1;
  ASkipped := 0;
  // de kop is de eerste regel die geen opmerking of lege regel is
  i := 0;
  while (i < AList.Count) and Mc303IsSettingsComment(AList[i]) do
    Inc(i);
  if (i >= AList.Count) or not Mc303SettingsHeaderOk(AList[i]) then Exit;
  Result := 0;
  Inc(i);
  while i < AList.Count do
  begin
    if not Mc303IsSettingsComment(AList[i]) then
    begin
      if Mc303ParseSettingsLine(AList[i], lId, lPart, lValue) then
      begin
        SetParam(lId, lPart, lValue);
        if Assigned(FOnParamChange) then
          FOnParamChange(Self, lId, lPart, lValue);
        Inc(Result);
      end
      else
        Inc(ASkipped);
    end;
    Inc(i);
  end;
end;

{ ---- de MIDI-pagina en de schaal ---- }

procedure TMc303Frame.SetMidiChecks(const AChecks: TMidiChecks);
var
  lCount: Integer;
begin
  lCount := Length(FChecks.Checks);
  FChecks.SetChecks(AChecks);
  if Length(AChecks) <> lCount then
    PlaceChecks;
  // zoals in de VSR: het MIDI-tabblad is oranje zolang er iets niet klopt
  if MidiChecksAllOk(AChecks) then
    FTabs[5].Tint := clNone
  else
    FTabs[5].Tint := cAlertOrange;
end;

procedure TMc303Frame.ShowMidiPage;
begin
  PlaceChecks;
  FChecks.Visible := True;
  FChecks.BringToFront;
end;

function TMc303Frame.GetMidiVisible: Boolean;
begin
  Result := FChecks.Visible;
end;

{ Midden boven de pagina's, op de maat van het scherm en de gekozen schaal. }
procedure TMc303Frame.PlaceChecks;
var
  lDpi: Single;
  lWidth, lHeight, lTop: Integer;
begin
  lDpi := 1;
  if Screen.PixelsPerInch > 96 then
    lDpi := Screen.PixelsPerInch / 96;
  FChecks.FixedScale := lDpi * FScale / 100;
  lWidth := FChecks.PreferredWidth;
  lHeight := FChecks.PreferredHeight(Length(FChecks.Checks));
  lTop := FHeader.Height + (ClientHeight - FHeader.Height - lHeight) div 2;
  if lTop < FHeader.Height then
    lTop := FHeader.Height;
  FChecks.SetBounds((ClientWidth - lWidth) div 2, lTop, lWidth, lHeight);
  FChecks.Invalidate;
end;

procedure TMc303Frame.MidiCheckClick(Sender: TObject; AIndex: Integer);
begin
  if Assigned(FOnMidiCheckClick) then
    FOnMidiCheckClick(Self, AIndex);
end;

procedure TMc303Frame.MidiClose(Sender: TObject);
begin
  FChecks.Visible := False;
end;

const
  cDesignWidth = 900;                          // het ontwerp: de kop van 84 en de pagina van 470
  cDesignHeight = 554;

function TMc303Frame.ScaledWidth: Integer;
begin
  Result := ScaleValue(cDesignWidth, FScale);
end;

function TMc303Frame.ScaledHeight: Integer;
begin
  Result := ScaleValue(cDesignHeight, FScale);
end;

procedure TMc303Frame.SetScale(APercent: Integer);
var
  i: Integer;
begin
  if APercent < 25 then APercent := 25;
  if APercent > 200 then APercent := 200;
  FScale := APercent;
  if FScaler = nil then
    FScaler := TScaler.Create;
  FScaler.Apply(FHeader, APercent);              // de kop
  FHeader.Height := ScaleValue(84, APercent);
  for i := Low(FPages) to High(FPages) do
    if FPages[i] <> nil then
      FPages[i].SetScale(APercent);
  if FChecks.Visible then
    PlaceChecks;
end;

{ ---- berichten ---- }

procedure TMc303Frame.SetParam(AId: TMc303ParamId; APart, AValue: Integer);
var
  i: Integer;
begin
  if (APart < 0) or (APart > MC303_MAX_SLOT) then Exit;
  FRegistry.SetValue(AId, APart, AValue);
  for i := Low(FPages) to High(FPages) do
    if FPages[i] <> nil then
      FPages[i].ValuesChanged(AId, APart);
end;

procedure TMc303Frame.SelectTone(APart, AValue: Integer);
begin
  FMixer1.SelectTone(APart, AValue);
end;

{ De gebruiker heeft iets veranderd: de pagina's verversen wat ervan afhangt, de kop toont de waarde en
  de host krijgt het te horen. }
procedure TMc303Frame.UserChange(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer);
var
  i: Integer;
begin
  for i := Low(FPages) to High(FPages) do
    if FPages[i] <> nil then
      FPages[i].ValuesChanged(AId, APart);
  ShowValue(AId, APart, AValue, True);
  if Assigned(FOnParamChange) then
    FOnParamChange(Self, AId, APart, AValue);
end;

{ Zet naam en waarde in de kop. APin: dit is de laatst gewijzigde waarde, die de kop blijft tonen als de
  muis nergens boven staat; anders is het de waarde onder de muis, die de kop alleen even toont. }
procedure TMc303Frame.ShowValue(AId: TMc303ParamId; APart, AValue: Integer; APin: Boolean);
var
  lName: string;
  lShown: Integer;
begin
  lName := Mc303Params[AId].Name;
  if AId = mpToneNumber then
  begin
    lName := 'Instrument: ' + FRegistry.ToneCaption(APart, AValue);
    lShown := Mc303TonePc(AValue);                         // het programmanummer
  end
  else
    lShown := AValue;
  if Mc303Params[AId].Scope = msDrum then
    lName := lName + Format('  (map %d, note %d %s)', [APart div MC303_DRUM_NOTES + 1,
      APart mod MC303_DRUM_NOTES, Mc303NoteName(APart mod MC303_DRUM_NOTES)])
  else if APart > 0 then
    lName := lName + '  (part ' + IntToStr(APart) + ')';
  FValueDisplay.Value := lShown;
  FValueName.Caption := lName;
  if APin then
  begin
    FPinnedName := lName;
    FPinnedValue := lShown;
  end;
end;

{ De muis staat boven een knop, fader, schakelaar, display of instrumentvakje: de kop toont zijn naam en
  waarde (zonder iets te veranderen) en de rij licht op. Weggaan zet de kop terug. }
procedure TMc303Frame.HoverChange(Sender: TObject; AIndex: Integer);
var
  i: Integer;
  lBind: TBinding;
begin
  if (AIndex >= 0) and (AIndex < FRegistry.Count) then
  begin
    lBind := FRegistry.Bind[AIndex];
    ShowValue(lBind.Id, lBind.Part, FRegistry.CachedValue(lBind.Id, lBind.Part), False);
  end
  else
  begin
    FValueName.Caption := FPinnedName;
    FValueDisplay.Value := FPinnedValue;
  end;
  for i := Low(FPages) to High(FPages) do
    if FPages[i] <> nil then
      FPages[i].Hover(AIndex);
end;

procedure TMc303Frame.NeedData(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer);
begin
  if Assigned(FOnNeedData) then
    FOnNeedData(Self, AFirst, ALast, APart);
end;

procedure TMc303Frame.NeedRange(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer);
begin
  if Assigned(FOnNeedRange) then
    FOnNeedRange(Self, AId, ASlot, ACount);
end;

end.
