program TestFrame;

{$mode objfpc}{$H+}

{ Controleert het scherm (TMc303Frame) en zijn pagina's zonder MIDI: het bouwt het frame, zet waarden
  met SetParam en kijkt wat de besturingen tonen, wisselt van pagina en kijkt wat er wordt opgevraagd, en
  controleert dat dezelfde parameter op twee pagina's gelijk blijft. Dit vangt fouten in de opbouw van
  de pagina's, het register en het koppelen op. Bouwen: lazbuild TestFrame.lpi (vanuit deze map);
  daarna ..\.build\TestFrame.exe. Het opent even een venster. }

uses
  Interfaces, Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, uGlassButton, uChoiceBox, uKnob, uFader, uMc303Sysex,
  uMc303Tones, uMc303Registry, uMc303Frame, uRolandMidiCheck, uRolandMidiView, uScaler, uMc303Page, uMc303PageMixer1, uMc303PageLfo,
  uMc303PageDrum, uSegDisplay, Graphics, uMc303Settings, uMc303PagePatterns, ComCtrls;

type
  TSink = class
    Params: Integer;
    LastId: TMc303ParamId;
    LastPart, LastValue: Integer;
    Needs: Integer;
    Ranges: Integer;
    LastRangeCount: Integer;
    LastRangeSlot: Integer;
    MidiClicks: Integer;
    LastMidiClick: Integer;
    procedure OnMidiClick(Sender: TObject; AIndex: Integer);
    procedure OnParam(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer);
    procedure OnNeed(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer);
    procedure OnRange(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer);
  end;

var
  gAll: TList;
  gChecks: Integer = 0;
  gFails: Integer = 0;

procedure TSink.OnParam(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer);
begin
  Inc(Params);
  LastId := AId;
  LastPart := APart;
  LastValue := AValue;
end;

procedure TSink.OnMidiClick(Sender: TObject; AIndex: Integer);
begin
  Inc(MidiClicks);
  LastMidiClick := AIndex;
end;

procedure TSink.OnNeed(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer);
begin
  Inc(Needs);
end;

procedure TSink.OnRange(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer);
begin
  Inc(Ranges);
  LastRangeCount := ACount;
  LastRangeSlot := ASlot;
end;

procedure Check(const AName, AExpected, AActual: string);
begin
  Inc(gChecks);
  if AExpected <> AActual then
  begin
    Inc(gFails);
    WriteLn('FOUT  ', AName);
    WriteLn('  verwacht: ', AExpected);
    WriteLn('  gekregen: ', AActual);
  end;
end;

procedure Walk(AParent: TWinControl);
var
  i: Integer;
begin
  for i := 0 to AParent.ControlCount - 1 do
  begin
    gAll.Add(AParent.Controls[i]);
    if AParent.Controls[i] is TWinControl then
      Walk(TWinControl(AParent.Controls[i]));
  end;
end;

function LabelWith(const ACaption: string): TLabel;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TLabel) and (TLabel(gAll[i]).Caption = ACaption) then
      Exit(TLabel(gAll[i]));
end;

procedure Refresh(AParent: TWinControl);
begin
  gAll.Clear;
  Walk(AParent);
end;

{ De N-de knop (vanaf 1) met deze hint, of nil. }
function KnobWith(const AHint: string; N: Integer): TKnob;
var
  i, lCount: Integer;
begin
  Result := nil;
  lCount := 0;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TKnob) and (TKnob(gAll[i]).Hint = AHint) then
    begin
      Inc(lCount);
      if lCount = N then Exit(TKnob(gAll[i]));
    end;
end;

function FaderWith(const AHint: string; N: Integer): TFader;
var
  i, lCount: Integer;
begin
  Result := nil;
  lCount := 0;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TFader) and (TFader(gAll[i]).Hint = AHint) then
    begin
      Inc(lCount);
      if lCount = N then Exit(TFader(gAll[i]));
    end;
end;

function BoxCaption(N: Integer): string;
var
  i, lCount: Integer;
begin
  Result := '(geen vakje)';
  lCount := 0;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TChoiceBox) and (TChoiceBox(gAll[i]).Hint = 'Choose the instrument') then
    begin
      Inc(lCount);
      if lCount = N then Exit(TChoiceBox(gAll[i]).Text);
    end;
end;

function KnobValue(const AHint: string; N: Integer): string;
var
  k: TKnob;
begin
  k := KnobWith(AHint, N);
  if k = nil then Result := '(geen knop)' else Result := IntToStr(k.Value);
end;

function FaderValue(const AHint: string; N: Integer): string;
var
  f: TFader;
begin
  f := FaderWith(AHint, N);
  if f = nil then Result := '(geen fader)' else Result := IntToStr(f.Value);
end;

type
  TChangeCounter = class
    Count: Integer;
    procedure Changed(Sender: TObject);
  end;

procedure TChangeCounter.Changed(Sender: TObject);
begin
  Inc(Count);
end;

var
  lBox, lRx: TChoiceBox;
  lCounter: TChangeCounter;
  lForm: TForm;
  lFrame: TMc303Frame;
  lSink: TSink;
  lPage: TKnob;
  lButton: TGlassButton;
  lView: TRolandMidiView;
  lChecks: TMidiChecks;
  lKnob: TKnob;
  lW, lLeft, lTop: Integer;
  lHead: TSegDisplay;
  lSetBox: TChoiceBox;
  lPatterns: TPatternsPage;
  lList, lAfter: TStringList;
  lCount, lLoaded, lSkipped: Integer;
  lMixer: TMixer1Page;
  lLfoPage: TLfoPage;
  lDrumPage: TDrumPage;
  lBefore, i: Integer;
begin
  Application.Initialize;
  lSink := TSink.Create;
  gAll := TList.Create;
  lForm := TForm.CreateNew(Application);
  lForm.ClientWidth := 900;
  lForm.ClientHeight := 640;
  lFrame := TMc303Frame.Create(lForm);
  lFrame.Parent := lForm;
  lFrame.Align := alClient;
  lFrame.OnParamChange := @lSink.OnParam;
  lFrame.OnNeedData := @lSink.OnNeed;
  lFrame.OnNeedRange := @lSink.OnRange;
  lForm.Show;
  Application.ProcessMessages;
  Refresh(lForm);

  // de paginakeuze
  lPage := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TKnob) and (TKnob(gAll[i]).Max = 7) and (TKnob(gAll[i]).Labels.Count = 8) and (TKnob(gAll[i]).Labels[0] = 'sys-effects') then
      lPage := TKnob(gAll[i]);
  Check('de paginakeuze bestaat', 'True', BoolToStr(lPage <> nil, True));
  if lPage = nil then Halt(2);
  Check('begint op de eerste pagina', '0', IntToStr(lPage.Value));

  // het frame is gebouwd (zonder de drum-rijen, die komen bij het eerste tonen)
  lBefore := gAll.Count;
  Check('er zijn veel besturingen (zonder de drum-rijen)', 'True', BoolToStr(lBefore > 600, True));
  Check('nog niets opgevraagd', '0', IntToStr(lSink.Needs + lSink.Ranges));
  Check('een systeemknop staat op zijn standaard (reverb macro)', '4', KnobValue('Reverb Macro', 1));

  // waarden van de MC-303 komen op de goede plek (zonder OnParamChange)
  lFrame.SetParam(mpReverbMacro, 0, 6);
  Check('systeemparameter via SetParam', '6', KnobValue('Reverb Macro', 1));
  lFrame.SetParam(mpPartLevel, 3, 90);
  Check('level deel 3', '90', FaderValue('Part Level', 3));
  Check('level deel 4 blijft standaard', '100', FaderValue('Part Level', 4));
  lFrame.SetParam(mpPartLevel, 300, 5);                      // buiten het bereik: genegeerd
  Check('een deel buiten het bereik doet niets', '100', FaderValue('Part Level', 4));
  Check('SetParam meldt niets terug', '0', IntToStr(lSink.Params));

  // instrumentnamen, ook bij een ritmepart
  lFrame.SetParam(mpToneNumber, 5, Mc303ToneValue(71, 35));
  Check('instrument deel 5', 'Sky Vox', BoxCaption(5));
  lFrame.SetParam(mpToneNumber, 10, Mc303ToneValue(64, 41));
  Check('deel 10 is nog een gewone part', 'Ac.Piano', BoxCaption(10));
  lFrame.SetParam(mpUseForRhythm, 10, 1);
  Check('deel 10 wordt een ritmepart: de ritmeset', 'House Set', BoxCaption(10));

  // een instrument kiezen meldt het
  lFrame.SelectTone(2, Mc303ToneValue(65, 58));
  Check('gekozen instrument in het vakje', '12str.Guitar', BoxCaption(2));
  Check('de keuze is gemeld', '1', IntToStr(lSink.Params));
  Check('gemeld: de parameter', 'Tone Number', Mc303Params[lSink.LastId].Name);
  Check('gemeld: het deel', '2', IntToStr(lSink.LastPart));
  Check('gemeld: de waarde', IntToStr(Mc303ToneValue(65, 58)), IntToStr(lSink.LastValue));

  // dezelfde parameter op twee pagina's: attack staat op de mixer- en op de LFO-pagina
  lFrame.SetParam(mpToneAttack, 1, 112);
  Check('attack deel 1 op de mixerpagina', '112', KnobValue('Tone Modify 5 (Attack)', 1));
  Check('attack deel 1 op de LFO-pagina', '112', KnobValue('Tone Modify 5 (Attack)', 17));
  lSink.Params := 0;
  KnobWith('Tone Modify 5 (Attack)', 1).Value := 40;          // de gebruiker draait aan de mixerknop
  Check('de gebruiker draait: een melding', '1', IntToStr(lSink.Params));
  Check('...en de LFO-pagina volgt', '40', KnobValue('Tone Modify 5 (Attack)', 17));
  KnobWith('Tone Modify 5 (Attack)', 17).Value := 70;         // en andersom
  Check('de LFO-knop draaien: de mixerknop volgt', '70', KnobValue('Tone Modify 5 (Attack)', 1));

  // pagina's wisselen vraagt op wat in beeld komt
  lSink.Needs := 0;
  lSink.Ranges := 0;
  lPage.Value := 1;                                           // mixer setup 1: al bij het verbinden gevraagd
  Check('mixer setup 1 vraagt niets extra', '0', IntToStr(lSink.Needs + lSink.Ranges));
  lPage.Value := 3;                                           // LFO/ADSR
  Check('LFO/ADSR vraagt 8 dingen voor het ene part (golfvorm, 6 bronnen, tone modify)', '8', IntToStr(lSink.Needs));
  lSink.Needs := 0;
  lPage.Value := 2;                                           // mixer setup 2
  Check('mixer setup 2 vraagt 1 reeks per part', '16', IntToStr(lSink.Needs));
  lSink.Needs := 0;
  lPage.Value := 4;                                           // drum setup: bouwt zijn rijen
  Check('drum setup vraagt 8 reeksen', '8', IntToStr(lSink.Ranges));
  Check('...van 109 noten', '109', IntToStr(lSink.LastRangeCount));
  Check('...vanaf kaart 1, noot 11', '11', IntToStr(lSink.LastRangeSlot));
  Check('niet iets anders', '0', IntToStr(lSink.Needs));
  Refresh(lForm);
  Check('de drum-rijen zijn gebouwd bij het eerste tonen', 'True', BoolToStr(gAll.Count > lBefore + 800, True));
  lSink.Ranges := 0;
  lFrame.RequestVisible;
  Check('RequestVisible op de drum-pagina vraagt opnieuw 8', '8', IntToStr(lSink.Ranges));
  lPage.Value := 0;
  lPage.Value := 4;
  Refresh(lForm);
  Check('opnieuw tonen bouwt niet nog eens', 'True', BoolToStr(gAll.Count < lBefore + 1200, True));
  lPage.Value := 0;                                           // sys-effects
  lSink.Needs := 0;
  lSink.Ranges := 0;
  lFrame.RequestVisible;
  Check('sys-effects vraagt niets extra', '0', IntToStr(lSink.Needs + lSink.Ranges));

  // drum: een andere kaart toont zijn eigen waarden
  lFrame.SetParam(mpDrumLevel, Mc303DrumSlot(0, 36), 33);
  lFrame.SetParam(mpDrumLevel, Mc303DrumSlot(1, 36), 44);
  Check('drum level noot 36 kaart 1', '33', FaderValue('Drum Level', 36 - 11 + 1));
  lPage.Value := 4;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TKnob) and (TKnob(gAll[i]).Max = 1) and (TKnob(gAll[i]).Labels.Count = 2) and
       (TKnob(gAll[i]).Labels[0] = 'MAP 1') then
      TKnob(gAll[i]).Value := 1;                              // kaart 2
  lSink.Ranges := 0;
  Check('drum level noot 36 kaart 2', '44', FaderValue('Drum Level', 36 - 11 + 1));
  KnobWith('Drum Panpot', 1).Value := 100;
  Check('de drum-knop meldt kaart 2 (plek 128 + noot 11)', IntToStr(Mc303DrumSlot(1, 11)), IntToStr(lSink.LastPart));

  // LFO: de tabel toont alle zes bronnen tegelijk, voor een part
  lFrame.SetParam(mpBendPitch, 1, $44);
  lPage.Value := 3;
  Check('MOD pitch (deel 1, nog standaard)', '64', KnobValue('MOD Pitch Control', 1));
  Check('BEND pitch toont meteen de waarde van deel 1', '68', KnobValue('BEND Pitch Control', 1));
  Check('...met het bendbereik (0..+24 semitonen)', '64', IntToStr(KnobWith('BEND Pitch Control', 1).Min));
  Check('...en mod heeft het mod-bereik', '40', IntToStr(KnobWith('MOD Pitch Control', 1).Min));
  Check('de laatste cel van de tabel bestaat (CC2 LFO2 TVA)', 'True',
    BoolToStr(KnobWith('CC2 LFO2 TVA Depth', 1) <> nil, True));
  Check('maar een part tegelijk', 'True', BoolToStr(KnobWith('CC2 LFO2 TVA Depth', 2) = nil, True));
  lSink.Params := 0;
  KnobWith('PAf LFO1 Rate Control', 1).Value := 100;          // een cel verdraaien meldt part 1
  Check('een cel meldt zijn parameter', 'PAf LFO1 Rate Control', Mc303Params[lSink.LastId].Name);
  Check('...en part 1', '1', IntToStr(lSink.LastPart));

  // een ander part kiezen: de cellen koppelen om en het nieuwe part wordt opgevraagd
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = '2') and (TGlassButton(gAll[i]).Parent is TLfoPage) then
      lButton := TGlassButton(gAll[i]);
  Check('de partknop 2 bestaat', 'True', BoolToStr(lButton <> nil, True));
  lSink.Needs := 0;
  lButton.Click;
  Check('part 2 kiezen vraagt 8 dingen', '8', IntToStr(lSink.Needs));
  Check('BEND pitch van part 2 (nog onbekend: standaard)', '66', KnobValue('BEND Pitch Control', 1));
  lFrame.SetParam(mpBendPitch, 2, $50);
  Check('BEND pitch van part 2 na het antwoord', '80', KnobValue('BEND Pitch Control', 1));
  Check('een nieuw part laat de waarde van part 1 niet zien', '64', KnobValue('PAf LFO1 Rate Control', 1));
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = '1') and (TGlassButton(gAll[i]).Parent is TLfoPage) then
      lButton := TGlassButton(gAll[i]);
  lButton.Click;
  Check('terug naar part 1: zijn BEND pitch', '68', KnobValue('BEND Pitch Control', 1));
  Check('...en zijn aangepaste PAf-cel', '100', KnobValue('PAf LFO1 Rate Control', 1));

  // het MIDI-paneel: dezelfde regels als het MIDI-tabblad van de VSR-880, zwevend boven de pagina's
  lPage.Value := 3;
  lView := lFrame.MidiView;
  Check('het MIDI-paneel is er', 'True', BoolToStr(lView <> nil, True));
  Check('het paneel is eerst dicht', 'False', BoolToStr(lFrame.MidiVisible, True));
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'MIDI setup') then
      lButton := TGlassButton(gAll[i]);
  lButton.Click;
  Check('de knop MIDI setup opent het paneel', 'True', BoolToStr(lFrame.MidiVisible, True));
  Check('...en de pagina blijft staan', '3', IntToStr(lPage.Value));
  lView.OnClose(lView);
  Check('de X sluit het paneel', 'False', BoolToStr(lFrame.MidiVisible, True));
  lPage.Value := 5;
  Check('de paginaknop op MIDI setup opent het paneel', 'True', BoolToStr(lFrame.MidiVisible, True));
  Check('...en springt terug naar de vorige pagina', '3', IntToStr(lPage.Value));
  Check('...die zichtbaar blijft', 'True', BoolToStr(KnobWith('MOD Pitch Control', 1).Parent.Visible, True));

  SetLength(lChecks, 4);
  for i := 0 to 3 do
  begin
    lChecks[i].Caption := 'regel ' + IntToStr(i);
    lChecks[i].Ok := i < 2;
    lChecks[i].Clickable := True;
  end;
  lFrame.SetMidiChecks(lChecks);
  Check('er zijn 4 regels', '4', IntToStr(Length(lView.Checks)));
  Check('niet alles goed: de knop is oranje', IntToStr(Integer(cAlertOrange)), IntToStr(Integer(lButton.Tint)));
  Check('het paneel past bij 4 regels', IntToStr(lView.PreferredHeight(4)), IntToStr(lView.Height));
  for i := 0 to 3 do
    lChecks[i].Ok := True;
  lFrame.SetMidiChecks(lChecks);
  Check('alles goed: de knop is weer gewoon', IntToStr(Integer(clNone)), IntToStr(Integer(lButton.Tint)));
  lFrame.OnMidiCheckClick := @lSink.OnMidiClick;
  lView.OnCheckClick(lView, 2);                               // wat een klik op een regel doorgeeft
  Check('een klik op een regel komt bij de host', '2', IntToStr(lSink.LastMidiClick));
  lView.OnClose(lView);

  // schalen: alles rekent vanaf de ontwerpmaat, dus terug naar 100% geeft precies het begin
  lPage.Value := 3;
  lKnob := KnobWith('MOD Pitch Control', 1);
  lW := lKnob.Width;
  lLeft := lKnob.Left;
  lTop := lKnob.Top;
  lFrame.SetScale(70);
  Check('70%: het scherm is 630 breed', '630', IntToStr(lFrame.ScaledWidth));
  Check('70%: een knop is 70% zo breed', IntToStr(ScaleValue(lW, 70)), IntToStr(lKnob.Width));
  Check('70%: ...en staat op 70% van zijn plek', IntToStr(ScaleValue(lLeft, 70)), IntToStr(lKnob.Left));
  lPage.Value := 4;                                            // de drum-rijen worden nu pas gebouwd
  lKnob := KnobWith(Mc303Params[mpDrumPanpot].Name, 1);
  Check('de later gebouwde drum-rijen staan ook op 70%', IntToStr(ScaleValue(22, 70)), IntToStr(lKnob.Width));
  lFrame.SetScale(85);
  Check('85%: de drumknop is 85%', IntToStr(ScaleValue(22, 85)), IntToStr(lKnob.Width));
  lFrame.SetScale(100);
  lKnob := KnobWith('MOD Pitch Control', 1);
  Check('terug op 100%: de breedte is weer precies zoals hij was', IntToStr(lW), IntToStr(lKnob.Width));
  Check('...de plek ook (links)', IntToStr(lLeft), IntToStr(lKnob.Left));
  Check('...en boven', IntToStr(lTop), IntToStr(lKnob.Top));
  Check('...en het scherm is weer 900 breed', '900', IntToStr(lFrame.ScaledWidth));
  Check('...en de drumknop is weer 22', '22', IntToStr(KnobWith(Mc303Params[mpDrumPanpot].Name, 1).Width));

  // de muis boven een besturing: de kop toont zijn waarde en de rij licht op
  lHead := nil;
  lMixer := nil;
  lLfoPage := nil;
  lDrumPage := nil;
  for i := 0 to gAll.Count - 1 do
  begin
    if (lHead = nil) and (TObject(gAll[i]) is TSegDisplay) and (TSegDisplay(gAll[i]).Height = 30) then lHead := TSegDisplay(gAll[i]);
    if TObject(gAll[i]) is TMixer1Page then lMixer := TMixer1Page(gAll[i]);
    if TObject(gAll[i]) is TLfoPage then lLfoPage := TLfoPage(gAll[i]);
    if TObject(gAll[i]) is TDrumPage then lDrumPage := TDrumPage(gAll[i]);
  end;
  lPage.Value := 1;
  lFrame.SetParam(mpPartPan, 3, 100);
  lFrame.SetParam(mpPartPan, 5, 20);
  lKnob := KnobWith(Mc303Params[mpPartPan].Name, 3);       // de pan van part 3
  Check('de kop heeft zijn display', 'True', BoolToStr(lHead <> nil, True));
  Check('niets licht op voor de muis erboven is', '-1', IntToStr(lMixer.LitRow));
  lKnob.Perform(CM_MOUSEENTER, 0, 0);
  Check('boven de pan van part 3: de kop toont 100', '100', IntToStr(lHead.Value));
  Check('...en part 3 licht op', '3', IntToStr(lMixer.LitRow));
  Check('...de knop heeft de lichtere kleur', IntToStr(Integer(TColor($BCB8B8))), IntToStr(Integer(lKnob.Color)));
  Check('...en de knop van part 5 niet', IntToStr(Integer(cPanelGrey)),
    IntToStr(Integer(KnobWith(Mc303Params[mpPartPan].Name, 5).Color)));
  KnobWith(Mc303Params[mpPartPan].Name, 5).Perform(CM_MOUSEENTER, 0, 0);   // naar een andere rij
  Check('de kop toont de pan van part 5: 20', '20', IntToStr(lHead.Value));
  Check('...en part 5 licht op', '5', IntToStr(lMixer.LitRow));
  Check('...part 3 is weer gewoon', IntToStr(Integer(cPanelGrey)), IntToStr(Integer(lKnob.Color)));
  lKnob := KnobWith(Mc303Params[mpPartPan].Name, 5);
  lKnob.Perform(CM_MOUSELEAVE, 0, 0);
  Application.ProcessMessages;
  Check('de muis weg: niets licht op', '-1', IntToStr(lMixer.LitRow));
  Check('...en de knop is weer gewoon', IntToStr(Integer(cPanelGrey)), IntToStr(Integer(lKnob.Color)));
  // tussen twee besturingen van dezelfde rij gaan: geen flikkering (de rij blijft)
  lKnob.Perform(CM_MOUSEENTER, 0, 0);
  lKnob.Perform(CM_MOUSELEAVE, 0, 0);
  lKnob.Perform(CM_MOUSEENTER, 0, 0);
  Application.ProcessMessages;
  Check('weggaan en meteen terug: de rij blijft oplichten', '5', IntToStr(lMixer.LitRow));
  lKnob.Perform(CM_MOUSELEAVE, 0, 0);
  Application.ProcessMessages;
  // de LFO-tabel: een rij is een bron
  lPage.Value := 3;
  KnobWith('BEND Pitch Control', 1).Perform(CM_MOUSEENTER, 0, 0);
  Check('LFO: de rij van bend (1)', '1', IntToStr(lLfoPage.LitRow));
  KnobWith('BEND Pitch Control', 1).Perform(CM_MOUSELEAVE, 0, 0);
  Application.ProcessMessages;
  // de drum-setup: een rij is een noot
  lPage.Value := 4;
  lKnob := KnobWith(Mc303Params[mpDrumPanpot].Name, 1);
  lKnob.Perform(CM_MOUSEENTER, 0, 0);
  Check('drum: de eerste rij is noot 11', '11', IntToStr(lDrumPage.LitRow));
  lKnob.Perform(CM_MOUSELEAVE, 0, 0);
  Application.ProcessMessages;
  Check('drum: weg', '-1', IntToStr(lDrumPage.LitRow));
  lPage.Value := 0;

  // de pagina met de naslaglijsten
  lPage.Value := 6;
  Refresh(lForm);
  lPatterns := nil;
  for i := 0 to gAll.Count - 1 do
    if TObject(gAll[i]) is TPatternsPage then lPatterns := TPatternsPage(gAll[i]);
  Check('de patronenpagina bestaat en is zichtbaar', 'True', BoolToStr((lPatterns <> nil) and lPatterns.Visible, True));
  Check('hij begint met de preset patterns: 133 regels', '133', IntToStr(lPatterns.List.Items.Count));
  Check('...met 5 kolommen', '5', IntToStr(lPatterns.List.Columns.Count));
  Check('de eerste regel is A-01', 'A-01', lPatterns.List.Items[0].Caption);
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'phrases') then
      lButton := TGlassButton(gAll[i]);
  lButton.Click;
  Check('phrases: 211 regels', '211', IntToStr(lPatterns.List.Items.Count));
  Check('...met 4 kolommen', '4', IntToStr(lPatterns.List.Columns.Count));
  lPatterns.Search.Text := 'trip hop';
  Check('zoeken op "trip hop" laat een deel zien', 'True',
    BoolToStr((lPatterns.List.Items.Count > 50) and (lPatterns.List.Items.Count < 211), True));
  lPatterns.Search.Text := 'zzzz';
  Check('zoeken op iets dat er niet is: geen regels', '0', IntToStr(lPatterns.List.Items.Count));
  lPatterns.Search.Text := '';
  Check('zoekveld leeg: weer alles', '211', IntToStr(lPatterns.List.Items.Count));
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'arpeggio') then
      lButton := TGlassButton(gAll[i]);
  lButton.Click;
  Check('arpeggio: 34 stijlen', '34', IntToStr(lPatterns.List.Items.Count));
  lPatterns.Search.Text := 'reggae';
  Check('zoeken op "reggae" geeft de stijl REGGAE', 'REGGAE', lPatterns.List.Items[0].Caption);
  lPatterns.Search.Text := '';
  lFrame.SetScale(70);
  Check('op 70% zijn de kolommen smaller', 'True', BoolToStr(lPatterns.List.Columns[0].Width < 150, True));
  lFrame.SetScale(100);
  Check('terug op 100%: de eerste kolom is weer 150', '150', IntToStr(lPatterns.List.Columns[0].Width));
  lPage.Value := 0;

  // de drumpagina toont de geluidsnamen van een ritmeset
  lPage.Value := 4;
  Refresh(lForm);
  lSetBox := nil;
  for i := 0 to gAll.Count - 1 do
    if TObject(gAll[i]) is TChoiceBox then lSetBox := TChoiceBox(gAll[i]);
  Check('de keuzelijst met ritmesets bestaat', 'True', BoolToStr(lSetBox <> nil, True));
  Check('...met 12 sets', '12', IntToStr(lSetBox.Items.Count));
  for i := 1 to MC303_PARTS do
    lFrame.SetParam(mpUseForRhythm, i, 0);                     // eerdere controles lieten ritmeparts achter
  Check('noot 36 heet in de TR909 Set "909 BD 1"', 'True', BoolToStr(LabelWith('909 BD 1') <> nil, True));
  lFrame.SetParam(mpToneNumber, 10, Mc303ToneValue(64, 81));    // part 10: de HipHop Set (PC 81)
  lFrame.SetParam(mpToneNumber, 11, Mc303ToneValue(64, 81));    // part 11 hetzelfde, voor kaart 2 (welke kaart nu getoond wordt, hangt van eerdere controles af)
  lFrame.SetParam(mpUseForRhythm, 11, 2);
  lFrame.SetParam(mpUseForRhythm, 10, 1);                       // ... en die gebruikt kaart 1
  Check('de keuzelijst volgt de ritmepart: HipHop Set', '11', IntToStr(lSetBox.ItemIndex));
  Check('...en noot 16 heet "Shake Clap"', 'True', BoolToStr(LabelWith('Shake Clap') <> nil, True));
  Check('...en de Mute-groep van noot 36 staat erbij', 'True', BoolToStr(LabelWith('BD') <> nil, True));
  lSetBox.ItemIndex := 1;                                       // de gebruiker kiest zelf de TR808 Set
  lSetBox.OnChange(lSetBox);
  Check('de gekozen set toont "78 Metal Beat" bij noot 73', 'True', BoolToStr(LabelWith('78 Metal Beat') <> nil, True));
  lFrame.SetParam(mpToneNumber, 10, Mc303ToneValue(64, 17));    // een andere set bij de parts
  lFrame.SetParam(mpToneNumber, 11, Mc303ToneValue(64, 17));
  Check('na een eigen keuze volgt de lijst de part niet meer', '1', IntToStr(lSetBox.ItemIndex));
  lPage.Value := 0;

  // instellingen opslaan en laden
  lList := TStringList.Create;
  lFrame.SetParam(mpPartLevel, 7, 33);
  lFrame.SetParam(mpMasterVolume, 0, 99);
  lFrame.SaveSettings(lList);
  Check('opslaan: de kop staat vooraan', MC303_SETTINGS_HEADER, lList[0]);
  Check('opslaan: een bekende waarde staat erbij', 'True', BoolToStr(lList.IndexOf('part 7|Part Level=33') > 0, True));
  Check('opslaan: ook een systeemwaarde', 'True', BoolToStr(lList.IndexOf('system|Master Volume=99') > 0, True));
  Check('opslaan: een nog onbekende waarde niet (part 12 level)', 'False',
    BoolToStr(lList.IndexOf('part 12|Part Level=127') >= 0, True));
  lCount := lList.Count;
  lFrame.SetParam(mpPartLevel, 7, 100);
  lFrame.SetParam(mpMasterVolume, 0, 10);
  lList.Add('# een opmerking');
  lList.Add('part 1|Bestaat Niet=3');
  lList.Add('part 20|Part Level=3');
  lSink.Params := 0;
  lLoaded := lFrame.LoadSettings(lList, lSkipped);
  Check('laden: het aantal toegepaste waarden is het aantal opgeslagen regels', IntToStr(lCount - 1), IntToStr(lLoaded));
  Check('laden: twee ongeldige regels, de opmerking telt niet', '2', IntToStr(lSkipped));
  Check('laden: elke waarde is aan de host gemeld', IntToStr(lCount - 1), IntToStr(lSink.Params));
  lAfter := TStringList.Create;
  lFrame.SaveSettings(lAfter);
  Check('laden: de part-waarde staat weer terug', 'True', BoolToStr(lAfter.IndexOf('part 7|Part Level=33') > 0, True));
  Check('laden: de systeemwaarde ook', 'True', BoolToStr(lAfter.IndexOf('system|Master Volume=99') > 0, True));
  lAfter.Free;
  lList.Clear;
  lList.Add('iets anders');
  lList.Add('part 7|Part Level=1');
  lSink.Params := 0;
  Check('een verkeerde kop: geladen wordt niets (-1)', '-1', IntToStr(lFrame.LoadSettings(lList, lSkipped)));
  Check('...en er wordt niets gemeld', '0', IntToStr(lSink.Params));
  lList.Clear;
  Check('een leeg bestand geeft -1', '-1', IntToStr(lFrame.LoadSettings(lList, lSkipped)));
  lList.Free;

  // de tabbladen volgen de paginaknop en andersom
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'drum setup') then
      lButton := TGlassButton(gAll[i]);
  Check('het tabblad "drum setup" bestaat', 'True', BoolToStr(lButton <> nil, True));
  Check('begint met sys-effects open', 'False', BoolToStr(lButton.Down, True));
  lButton.Click;
  Check('een klik op het tabblad zet de paginaknop', '4', IntToStr(lPage.Value));
  Check('...en toont de drumpagina', 'True', BoolToStr(lDrumPage.Visible, True));
  lPage.Value := 2;
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'mixer setup 2') then
      lButton := TGlassButton(gAll[i]);
  Check('de paginaknop verzet het tabblad', 'True', BoolToStr(lButton.Down, True));
  lFrame.ShowMidiPage;
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'MIDI setup') then
      lButton := TGlassButton(gAll[i]);
  Check('ShowMidiPage opent het MIDI-paneel', 'True', BoolToStr(lFrame.MidiVisible, True));
  Check('...en de MIDI-knop blijft een knop (geen tabblad)', 'False', BoolToStr(lButton.Down, True));
  lFrame.MidiView.OnClose(lFrame.MidiView);
  lPage.Value := 0;

  // de master-instellingen in de kop
  lFrame.SetParam(mpMasterVolume, 0, 90);
  Check('master volume: de knop toont 90', '90', IntToStr(KnobWith('Master Volume', 1).Value));
  Check('master pan begint in het midden (64)', '64', IntToStr(KnobWith('Master Pan', 1).Value));
  lFrame.SetParam(mpMasterKeyShift, 0, 70);
  Check('master key-shift: de knop toont 70', '70', IntToStr(KnobWith('Master Key-Shift', 1).Value));
  Check('key-shift loopt van 40 tot 88', '40 88', IntToStr(KnobWith('Master Key-Shift', 1).Min) + ' ' +
    IntToStr(KnobWith('Master Key-Shift', 1).Max));
  lBefore := lSink.Params;
  KnobWith('Master Volume', 1).Value := 50;
  Check('een draai aan master volume wordt gemeld', IntToStr(lBefore + 1), IntToStr(lSink.Params));
  Check('...als systeemparameter (deel 0) met de waarde 50', 'True 0 50',
    BoolToStr(lSink.LastId = mpMasterVolume, True) + ' ' + IntToStr(lSink.LastPart) + ' ' + IntToStr(lSink.LastValue));

  // sys-effects: master tune en voice reserve
  Check('master tune begint op 0 cent', 'True', BoolToStr(LabelWith('+0.0 cent') <> nil, True));
  Check('de master tune-knop loopt van 24 tot 2024', '24 2024', IntToStr(KnobWith('Master Tune', 1).Min) + ' ' +
    IntToStr(KnobWith('Master Tune', 1).Max));
  lFrame.SetParam(mpMasterTune, 0, $400 + 100);
  Check('1124 is +10.0 cent', 'True', BoolToStr(LabelWith('+10.0 cent') <> nil, True));
  lFrame.SetParam(mpMasterTune, 0, $400 - 5);
  Check('1019 is -0.5 cent', 'True', BoolToStr(LabelWith('-0.5 cent') <> nil, True));
  lBefore := lSink.Params;
  KnobWith('Master Tune', 1).Value := $400 + 20;
  Check('een draai aan de master tune wordt gemeld met de waarde 1044', 'True 0 1044 ' + IntToStr(lBefore + 1),
    BoolToStr(lSink.LastId = mpMasterTune, True) + ' ' + IntToStr(lSink.LastPart) + ' ' +
    IntToStr(lSink.LastValue) + ' ' + IntToStr(lSink.Params));
  Check('...en de tekst volgt: +2.0 cent', 'True', BoolToStr(LabelWith('+2.0 cent') <> nil, True));
  Check('de voice reserve telt 24 van 28', 'True', BoolToStr(LabelWith('total 24 of 28') <> nil, True));
  Check('16 voice reserve-knoppen', 'True', BoolToStr(KnobWith('Voice Reserve Part 10', 1) <> nil, True));
  lFrame.SetParam(Mc303VoiceReserveId(1), 0, 10);
  Check('deel 1 van 6 naar 10: totaal 28', 'True', BoolToStr(LabelWith('total 28 of 28') <> nil, True));
  lFrame.SetParam(Mc303VoiceReserveId(2), 0, 10);
  Check('daarboven: te veel', 'True', BoolToStr(Pos('total 36 of 28: too many', LabelWith(
    'total 36 of 28: too many, the MC-303 cannot reserve more than 28').Caption) = 1, True));
  lFrame.SetParam(Mc303VoiceReserveId(1), 0, 6);
  lFrame.SetParam(Mc303VoiceReserveId(2), 0, 2);
  Check('terug naar 24', 'True', BoolToStr(LabelWith('total 24 of 28') <> nil, True));

  // de scale tuning-pagina
  lPage.Value := 7;
  lButton := nil;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'scale tune') then
      lButton := TGlassButton(gAll[i]);
  Check('er is een tabblad scale tuning dat bij de paginaknop hoort', 'True', BoolToStr(lButton.Down, True));
  Check('twaalf knoppen, een per noot', 'True', BoolToStr((KnobWith('Scale Tuning C', 1) <> nil) and
    (KnobWith('Scale Tuning B', 1) <> nil), True));
  Check('de knop loopt van 0 tot 127 en begint op 64', '0 127 64', IntToStr(KnobWith('Scale Tuning E', 1).Min) +
    ' ' + IntToStr(KnobWith('Scale Tuning E', 1).Max) + ' ' + IntToStr(KnobWith('Scale Tuning E', 1).Value));
  Check('...en toont 0 cent', 'True', BoolToStr(LabelWith('0') <> nil, True));
  lFrame.SetParam(mpScaleTuningD, 1, $40 + 4);
  lFrame.SetParam(mpScaleTuningE, 1, $40 - 14);
  Check('part 1: D op +4 cent', '68', IntToStr(KnobWith('Scale Tuning D', 1).Value));
  Check('...en E op -14 cent', 'True', BoolToStr(LabelWith('-14') <> nil, True));
  lBefore := lSink.Params;
  KnobWith('Scale Tuning F', 1).Value := $40 + 7;
  Check('een draai wordt gemeld voor part 1 (waarde 71)', 'True 1 71 ' + IntToStr(lBefore + 1),
    BoolToStr(lSink.LastId = mpScaleTuningF, True) + ' ' + IntToStr(lSink.LastPart) + ' ' +
    IntToStr(lSink.LastValue) + ' ' + IntToStr(lSink.Params));
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TGlassButton) and (TGlassButton(gAll[i]).Caption = 'just (C)') then
      lButton := TGlassButton(gAll[i]);
  lBefore := lSink.Params;
  lButton.Click;                                                     // de zuivere stemming voor part 1
  Check('"just (C)": de A staat op -16 cent (48)', '48', IntToStr(KnobWith('Scale Tuning A', 1).Value));
  Check('...en de Es op +16 (80)', '80', IntToStr(KnobWith('Scale Tuning D#', 1).Value));
  Check('...en elke wijziging is gemeld (9 noten veranderden)', '9', IntToStr(lSink.Params - lBefore));
  lPage.Value := 1;

  // een part naar een andere part kopieren
  lFrame.SetParam(mpPartLevel, 6, 77);
  lFrame.SetParam(mpPartPan, 6, 30);
  lFrame.SetParam(mpRxChannel, 6, 9);
  lFrame.SetParam(mpToneCutoff, 6, $50);
  lFrame.SetParam(mpScaleTuningE, 6, $40 - 14);
  lFrame.SetParam(mpRxChannel, 7, 12);
  lFrame.SetParam(mpPartLevel, 7, 5);
  lBefore := lSink.Params;
  lCount := lFrame.CopyPart(6, 7, lSkipped);
  Check('het kopieren geeft het aantal bekende waarden terug (level, pan, cutoff, schaalstemming)', 'True', BoolToStr(lCount >= 4, True));
  Check('...en meldt elke waarde aan de host', IntToStr(lCount), IntToStr(lSink.Params - lBefore));
  Check('...er zijn waarden die part 6 niet kent (niet alles is gelezen)', 'True', BoolToStr(lSkipped > 0, True));
  Check('level van part 7 is nu dat van part 6', '77', FaderValue(Mc303Params[mpPartLevel].Name, 7));
  Check('de pan ook', '30', KnobValue(Mc303Params[mpPartPan].Name, 7));
  Check('de cutoff ook', '80', KnobValue(Mc303Params[mpToneCutoff].Name, 7));
  Check('de schaalstemming ook', '50', IntToStr(lFrame.ParamValue(mpScaleTuningE, 7)));
  Check('het ontvangstkanaal van part 7 blijft zoals het was (12)', '12',
    IntToStr(lFrame.ParamValue(mpRxChannel, 7)));
  Check('het bronpart blijft zoals het was', '77', FaderValue(Mc303Params[mpPartLevel].Name, 6));
  Check('naar zichzelf kopieren kan niet', '-1', IntToStr(lFrame.CopyPart(6, 6, lSkipped)));
  Check('part 0 bestaat niet', '-1', IntToStr(lFrame.CopyPart(0, 3, lSkipped)));
  Check('part 17 bestaat niet', '-1', IntToStr(lFrame.CopyPart(6, 17, lSkipped)));
  lSink.Needs := 0;
  lFrame.RequestPart(6);
  Check('RequestPart vraagt alle onderdelen van een part op (12 opvragingen)', '12', IntToStr(lSink.Needs));

  // het ontvangstkanaal per part (mixer setup 1)
  lRx := nil;
  lCount := 0;
  for i := 0 to gAll.Count - 1 do
    if (TObject(gAll[i]) is TChoiceBox) and (TChoiceBox(gAll[i]).Hint = Mc303Params[mpRxChannel].Name) then
    begin
      Inc(lCount);
      if lCount = 4 then lRx := TChoiceBox(gAll[i]);
    end;
  Check('mixer setup 1 heeft 16 kanaalboxen', '16', IntToStr(lCount));
  lFrame.SetParam(mpRxChannel, 4, 3);
  Check('kanaalwaarde 3 is kanaal 4', '4', lRx.Text);
  lFrame.SetParam(mpRxChannel, 4, 16);
  Check('kanaalwaarde 16 is uit', 'off', lRx.Text);
  lBefore := lSink.Params;
  lRx.Step(-1);
  Check('een pijl kiest kanaal 16 en meldt het', IntToStr(lBefore + 1), IntToStr(lSink.Params));
  Check('...als Rx. Channel van part 4 met waarde 15', 'True 4 15',
    BoolToStr(lSink.LastId = mpRxChannel, True) + ' ' + IntToStr(lSink.LastPart) + ' ' + IntToStr(lSink.LastValue));

  // de keuzebox (uChoiceBox): kopjes worden overgeslagen, stappen loopt rond, OnChange alleen bij een keuze
  lBox := TChoiceBox.Create(lForm);
  lBox.Parent := lForm;
  lCounter := TChangeCounter.Create;
  lBox.OnChange := @lCounter.Changed;
  lBox.AddHeader('bank');
  lBox.AddItem('one', 11);
  lBox.AddItem('two', 22);
  lBox.AddHeader('bank 2');
  lBox.AddItem('three', 33);
  Check('de keuzebox heeft 5 regels', '5', IntToStr(lBox.Items.Count));
  Check('het kopje is geen keuze', 'True', BoolToStr(lBox.IsHeader(0) and lBox.IsHeader(3), True));
  Check('IndexOfTag(22) is 2', '2', IntToStr(lBox.IndexOfTag(22)));
  lBox.ItemIndex := 1;
  Check('ItemIndex zetten geeft geen OnChange', '0', IntToStr(lCounter.Count));
  Check('de tekst is het gekozen item', 'one', lBox.Text);
  lBox.Step(1);
  Check('volgende: two', 'two', lBox.Text);
  lBox.Step(1);
  Check('volgende slaat het kopje over: three', 'three', lBox.Text);
  lBox.Step(1);
  Check('na het laatste weer het eerste: one', 'one', lBox.Text);
  lBox.Step(-1);
  Check('vorige loopt terug rond: three', 'three', lBox.Text);
  Check('elke stap gaf een OnChange', '4', IntToStr(lCounter.Count));
  lBox.Text := 'unknown';
  Check('een tekst zonder item: ItemIndex -1', '-1', IntToStr(lBox.ItemIndex));
  Check('...en de tekst wordt getoond', 'unknown', lBox.Text);
  lBox.Step(1);
  Check('stappen vanaf niets begint bij het eerste item', 'one', lBox.Text);
  lBox.Clear;
  Check('Clear leegt de lijst', '0', IntToStr(lBox.Items.Count));
  lCounter.Free;

  WriteLn(gChecks - gFails, ' van ', gChecks, ' controles goed');
  lForm.Free;
  if gFails > 0 then Halt(1);
end.
