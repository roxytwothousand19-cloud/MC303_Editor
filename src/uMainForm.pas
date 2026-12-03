unit uMainForm;

{$mode objfpc}{$H+}

{ Het hoofdvenster van de standalone MC-303-editor. Het zet het editor-frame in een venster en
  regelt de MIDI-verbinding: poorten kiezen, verbinden, verdraaide knoppen versturen en wat de
  MC-303 terugmeldt op de knoppen zetten. Het frame zelf kent geen MIDI, zodat de VSR-880 het
  later met zijn eigen verbinding kan hosten. }

interface

uses
  Classes, SysUtils, StrUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, IniFiles,
  uGlassButton, uChoiceBox, uMc303Registry, uMc303Frame, uMc303Sysex, uMc303MidiChecks, uMc303Settings, uMc303CopyDialog, uRolandSysEx,
  uRolandChannel;

type
  TMainForm = class(TForm)
    Editor: TMc303Frame;
  private
    FChannel: TRolandChannel;
    FTimer: TTimer;
    FTopBar: TPanel;
    FInBox: TChoiceBox;
    FOutBox: TChoiceBox;
    FConnect: TGlassButton;
    FScaleBox: TChoiceBox;
    FTestUntil: Int64;                   // tot dit moment (ms) heet de MIDI-test "bezig"
    FNextChecks: Int64;                  // wanneer de regels van de MIDI-pagina weer bijgewerkt worden
    FStatus: TLabel;
    FLog: TMemo;
    FLogPanel: TPanel;                   // de balk "MIDI log" met daaronder het logvenster
    FLogBar: TPanel;
    FLogButton: TGlassButton;
    FSaveButton: TGlassButton;
    FLoadButton: TGlassButton;
    FCopyButton: TGlassButton;
    FFilesDir: string;                   // de map van de laatst gebruikte instellingenbestanden
    FLogOpen: Boolean;
    procedure BuildControls;
    procedure FillPorts;
    procedure SelectSaved(ABox: TChoiceBox; const AName: string);
    procedure SaveSettings;
    procedure ConnectClick(Sender: TObject);
    procedure DoConnect;
    procedure RunTest;
    procedure NextPort;
    procedure MidiCheckClick(Sender: TObject; AIndex: Integer);
    procedure RefreshChecks;
    procedure ScaleChange(Sender: TObject);
    procedure ApplyScale;
    procedure FitWindow;
    procedure LogBarClick(Sender: TObject);
    procedure SetLogOpen(AValue: Boolean);
    procedure SaveFileClick(Sender: TObject);
    procedure LoadFileClick(Sender: TObject);
    procedure CopyPartClick(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure ParamChange(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer);
    procedure NeedData(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer);
    procedure NeedRange(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer);
    procedure ChannelDt1(Sender: TObject; AAddress: Integer; const AData: TBytes);
    procedure ChannelMidi(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
    procedure RequestAll;
    procedure UpdateStatus;
    function IniName: string;
  public
    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

const
  cMaxLogLines = 300;
  cLogBarHeight = 34;                  // de balk boven het log
  cLogHeight = 110;                    // het logvenster zelf als het open is

{ "Steinberg UR22-1 0" -> "Steinberg UR22-1": Windows zet een volgnummer achter de poortnaam, dat
  kan bij een andere aansluiting veranderen. }
function StripPortIndex(const AName: string): string;
var
  lPos: Integer;
begin
  Result := Trim(AName);
  lPos := Length(Result);
  while (lPos > 0) and (Result[lPos] in ['0'..'9']) do
    Dec(lPos);
  if (lPos > 0) and (lPos < Length(Result)) and (Result[lPos] = ' ') then
    Result := Trim(Copy(Result, 1, lPos));
end;

function HexString(const ABytes: TBytes): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(ABytes) do
  begin
    if i > 0 then Result := Result + ' ';
    Result := Result + IntToHex(ABytes[i], 2);
  end;
end;

constructor TMainForm.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);
  FChannel := TRolandChannel.Create(Mc303Profile, MC303_DEVICE_DEFAULT, 40, 'MC303');
  FChannel.OnDt1 := @ChannelDt1;
  FChannel.OnMidi := @ChannelMidi;
  BuildControls;
  Editor.OnParamChange := @ParamChange;
  Editor.OnNeedData := @NeedData;
  Editor.OnNeedRange := @NeedRange;
  Editor.OnMidiCheckClick := @MidiCheckClick;
  FillPorts;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 10;
  FTimer.OnTimer := @TimerTick;
  if FScaleBox.ItemIndex < 0 then FScaleBox.ItemIndex := 0;
  ApplyScale;
  Editor.ShowMidiPage;                 // zonder verbinding is dit het scherm dat telt
  UpdateStatus;
end;

destructor TMainForm.Destroy;
begin
  FTimer.Enabled := False;
  SaveSettings;
  FChannel.Free;
  inherited Destroy;
end;

procedure TMainForm.BuildControls;
var
  lLabel: TLabel;
begin
  FTopBar := TPanel.Create(Self);
  FTopBar.Parent := Self;
  FTopBar.Align := alTop;
  FTopBar.Height := 36;
  FTopBar.BevelOuter := bvNone;
  FTopBar.ParentColor := False;
  FTopBar.Color := cPanelGrey;

  lLabel := TLabel.Create(Self);
  lLabel.Parent := FTopBar;
  lLabel.Caption := 'MIDI in';
  lLabel.SetBounds(8, 11, 44, 16);

  FInBox := TChoiceBox.Create(Self);
  FInBox.Parent := FTopBar;
  FInBox.SetBounds(56, 6, 190, 24);

  lLabel := TLabel.Create(Self);
  lLabel.Parent := FTopBar;
  lLabel.Caption := 'out';
  lLabel.SetBounds(254, 11, 24, 16);

  FOutBox := TChoiceBox.Create(Self);
  FOutBox.Parent := FTopBar;
  FOutBox.SetBounds(282, 6, 190, 24);

  FConnect := TGlassButton.Create(Self);
  FConnect.Parent := FTopBar;
  FConnect.Caption := 'Connect';
  FConnect.SetBounds(480, 3, 80, 30);
  FConnect.OnClick := @ConnectClick;

  FStatus := TLabel.Create(Self);
  FStatus.Parent := FTopBar;
  lLabel := TLabel.Create(Self);
  lLabel.Parent := FTopBar;
  lLabel.Caption := 'size';
  lLabel.SetBounds(568, 11, 28, 16);

  FScaleBox := TChoiceBox.Create(Self);
  FScaleBox.Parent := FTopBar;
  FScaleBox.Items.CommaText := '100%,85%,70%';
  FScaleBox.SetBounds(598, 6, 104, 24);
  FScaleBox.OnChange := @ScaleChange;

  FStatus.SetBounds(712, 11, 184, 16);

  // het logvenster, met een balk erboven om het in en uit te klappen
  FLogPanel := TPanel.Create(Self);
  FLogPanel.Parent := Self;
  FLogPanel.Align := alBottom;
  FLogPanel.BevelOuter := bvNone;
  FLogBar := TPanel.Create(Self);
  FLogBar.Parent := FLogPanel;
  FLogBar.Align := alTop;
  FLogBar.Height := cLogBarHeight;
  FLogBar.BevelOuter := bvNone;
  FLogBar.ParentColor := False;
  FLogBar.Color := cPanelGrey;
  FLogButton := TGlassButton.Create(Self);
  FLogButton.Parent := FLogBar;
  FLogButton.SetBounds(8, 2, 110, 30);
  FLogButton.Caption := 'MIDI log';
  FLogButton.AutoToggle := True;
  FLogButton.Hint := 'Show or hide the log of MIDI messages';
  FLogButton.ShowHint := True;
  FLogButton.OnClick := @LogBarClick;
  FSaveButton := TGlassButton.Create(Self);
  FSaveButton.Parent := FLogBar;
  FSaveButton.SetBounds(128, 2, 80, 30);
  FSaveButton.Caption := 'Save';
  FSaveButton.Hint := 'Save the settings the editor knows to a file';
  FSaveButton.ShowHint := True;
  FSaveButton.OnClick := @SaveFileClick;
  FLoadButton := TGlassButton.Create(Self);
  FLoadButton.Parent := FLogBar;
  FLoadButton.SetBounds(214, 2, 80, 30);
  FLoadButton.Caption := 'Load';
  FLoadButton.Hint := 'Load settings from a file and send them to the MC-303';
  FLoadButton.ShowHint := True;
  FLoadButton.OnClick := @LoadFileClick;
  FCopyButton := TGlassButton.Create(Self);
  FCopyButton.Parent := FLogBar;
  FCopyButton.SetBounds(300, 2, 100, 30);
  FCopyButton.Caption := 'Copy part';
  FCopyButton.Hint := 'Copy the settings of one part to another part';
  FCopyButton.ShowHint := True;
  FCopyButton.OnClick := @CopyPartClick;
  FLog := TMemo.Create(Self);
  FLog.Parent := FLogPanel;
  FLog.Align := alClient;
  FLog.ReadOnly := True;
  FLog.ScrollBars := ssVertical;
  FLog.Font.Name := 'Courier New';
  FLog.Font.Size := 8;
  FLogOpen := True;
  SetLogOpen(True);
end;

function TMainForm.IniName: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.ini');
end;

procedure TMainForm.SelectSaved(ABox: TChoiceBox; const AName: string);
var
  i: Integer;
begin
  if AName = '' then Exit;
  i := ABox.Items.IndexOf(AName);
  if i < 0 then
    for i := 0 to ABox.Items.Count - 1 do
      if StripPortIndex(ABox.Items[i]) = StripPortIndex(AName) then
        Break;
  if (i >= 0) and (i < ABox.Items.Count) then
    ABox.ItemIndex := i;
end;

procedure TMainForm.FillPorts;
var
  lIns, lOuts: TStringList;
  lIni: TIniFile;
begin
  lIns := TStringList.Create;
  lOuts := TStringList.Create;
  try
    FChannel.ListPorts(lIns, lOuts);
    FInBox.Items.Assign(lIns);
    FOutBox.Items.Assign(lOuts);
  finally
    lOuts.Free;
    lIns.Free;
  end;
  lIni := TIniFile.Create(IniName);
  try
    SelectSaved(FInBox, lIni.ReadString('midi', 'in', ''));
    SelectSaved(FOutBox, lIni.ReadString('midi', 'out', ''));
    FScaleBox.ItemIndex := lIni.ReadInteger('view', 'size', 0);
    SetLogOpen(lIni.ReadBool('view', 'log', True));
    FFilesDir := lIni.ReadString('files', 'dir', '');
  finally
    lIni.Free;
  end;
  if (FInBox.ItemIndex < 0) and (FInBox.Items.Count > 0) then FInBox.ItemIndex := 0;
  if (FOutBox.ItemIndex < 0) and (FOutBox.Items.Count > 0) then FOutBox.ItemIndex := 0;
end;

procedure TMainForm.SaveSettings;
var
  lIni: TIniFile;
begin
  try
    lIni := TIniFile.Create(IniName);
    try
      if FInBox.ItemIndex >= 0 then lIni.WriteString('midi', 'in', FInBox.Text);
      if FOutBox.ItemIndex >= 0 then lIni.WriteString('midi', 'out', FOutBox.Text);
      if FScaleBox.ItemIndex >= 0 then lIni.WriteInteger('view', 'size', FScaleBox.ItemIndex);
      lIni.WriteBool('view', 'log', FLogOpen);
      if FFilesDir <> '' then lIni.WriteString('files', 'dir', FFilesDir);
    finally
      lIni.Free;
    end;
  except
    // de ini is niet te schrijven (bijvoorbeeld een map zonder schrijfrecht): niet erg
  end;
end;

procedure TMainForm.ConnectClick(Sender: TObject);
begin
  if FChannel.Connected then
  begin
    FChannel.Close;
    FConnect.Caption := 'Connect';
  end
  else
    DoConnect;
  UpdateStatus;
  RefreshChecks;
end;

{ Opent de gekozen poorten en vraagt wat de MC-303 nu heeft. }
procedure TMainForm.DoConnect;
begin
  if (FInBox.ItemIndex < 0) or (FOutBox.ItemIndex < 0) then
    Exit;
  if FChannel.Open(StripPortIndex(FInBox.Text), StripPortIndex(FOutBox.Text)) then
  begin
    FConnect.Caption := 'Disconnect';
    SaveSettings;
    FChannel.ResetAnswer;
    FChannel.RequestIdentity;
    RequestAll;
    Editor.RequestVisible;
    FTestUntil := GetTickCount64 + 2000;
  end;
end;

{ De test van de MIDI-pagina: nog eens vragen of de MC-303 antwoordt (Identity Request en een
  systeemparameter). Het antwoord zet de regels op "klopt". }
procedure TMainForm.RunTest;
var
  lId: TMc303ParamId;
begin
  if not FChannel.Connected then
  begin
    DoConnect;
    Exit;
  end;
  FChannel.ResetAnswer;
  FChannel.RequestIdentity;
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    if Mc303Params[lId].Scope = msSystem then
    begin
      FChannel.RequestData(Mc303Addr(lId), 1);
      Break;
    end;
  FTestUntil := GetTickCount64 + 2000;
end;

{ Een klik op de poortregel: de volgende poort van de lijst (als er meer zijn) en opnieuw verbinden. }
procedure TMainForm.NextPort;
begin
  if FChannel.Connected then
    FChannel.Close;
  if FInBox.Items.Count > 0 then
    FInBox.ItemIndex := (FInBox.ItemIndex + 1) mod FInBox.Items.Count;
  if FOutBox.Items.Count > 0 then
    FOutBox.ItemIndex := (FOutBox.ItemIndex + 1) mod FOutBox.Items.Count;
  FConnect.Caption := 'Connect';
  DoConnect;
end;

procedure TMainForm.MidiCheckClick(Sender: TObject; AIndex: Integer);
begin
  if AIndex = MIDI_CHECK_PORT then
  begin
    if FChannel.Connected then
      NextPort
    else
      DoConnect;
  end
  else
    RunTest;
  UpdateStatus;
  RefreshChecks;
end;

{ Zet de stand van de verbinding als regels op de MIDI-pagina (de pagina tekent alleen opnieuw als er
  iets veranderd is). }
procedure TMainForm.RefreshChecks;
var
  lStatus: TMidiStatus;
  lModel: TBytes;
begin
  lStatus.InName := StripPortIndex(FInBox.Text);
  lStatus.OutName := StripPortIndex(FOutBox.Text);
  lStatus.Connected := FChannel.Connected;
  lStatus.TxCount := FChannel.TxCount;
  lStatus.RxCount := FChannel.RxCount;
  lStatus.Answered := FChannel.Answered;
  lStatus.Testing := FChannel.Connected and (not FChannel.Answered) and (GetTickCount64 < FTestUntil);
  lStatus.DeviceId := FChannel.DeviceId;
  lModel := FChannel.Profile.ModelId;
  if Length(lModel) > 0 then
    lStatus.ModelId := lModel[High(lModel)]
  else
    lStatus.ModelId := 0;
  lStatus.Error := FChannel.LastError;
  Editor.SetMidiChecks(BuildMidiChecks(lStatus));
end;

{ De grootte van het scherm: 100%, 85% of 70% van het ontwerp. }
procedure TMainForm.ScaleChange(Sender: TObject);
begin
  ApplyScale;
  SaveSettings;
end;

{ Zet het venster op de maat van het scherm, de bovenbalk en het log (open of dicht). }
procedure TMainForm.FitWindow;
begin
  ClientWidth := Editor.ScaledWidth;
  ClientHeight := FTopBar.Height + Editor.ScaledHeight + FLogPanel.Height;
end;

{ Het log in- of uitklappen: de balk blijft staan, het venster wordt even hoger of lager. }
procedure TMainForm.SetLogOpen(AValue: Boolean);
begin
  FLogOpen := AValue;
  FLog.Visible := AValue;
  FLogButton.Down := AValue;
  if AValue then
  begin
    FLogPanel.Height := cLogBarHeight + cLogHeight;
  end
  else
  begin
    FLogPanel.Height := cLogBarHeight;
  end;
  FitWindow;
end;

const
  cSettingsFilter = 'MC-303 settings (*.mc303)|*.mc303|All files (*.*)|*.*';

{ Bewaart alle waarden die het scherm kent in een bestand (zie uMc303Settings). Alleen wat uit de MC-303
  gelezen of door jou veranderd is staat erin: open eerst de pagina's die je mee wilt nemen (bijvoorbeeld
  de drum-setup) en laat ze hun waarden lezen. }
procedure TMainForm.SaveFileClick(Sender: TObject);
var
  lDialog: TSaveDialog;
  lList: TStringList;
begin
  lDialog := TSaveDialog.Create(nil);
  lList := TStringList.Create;
  try
    lDialog.Title := 'Save MC-303 settings';
    lDialog.Filter := cSettingsFilter;
    lDialog.DefaultExt := 'mc303';
    lDialog.InitialDir := FFilesDir;
    lDialog.Options := lDialog.Options + [ofOverwritePrompt];
    if not lDialog.Execute then Exit;
    Editor.SaveSettings(lList);
    try
      lList.SaveToFile(lDialog.FileName);
    except
      on E: Exception do
      begin
        MessageDlg('MC-303 editor', 'Could not save the file: ' + E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;
    FFilesDir := ExtractFilePath(lDialog.FileName);
    SaveSettings;
    MessageDlg('MC-303 editor', Format('Saved %d values to %s.', [lList.Count - 1, ExtractFileName(lDialog.FileName)]),
      mtInformation, [mbOK], 0);
  finally
    lList.Free;
    lDialog.Free;
  end;
end;

{ Laadt een bestand: de waarden komen op het scherm en (als er verbonden is) gaan naar de MC-303. Dat
  overschrijft wat de MC-303 nu heeft, dus er wordt eerst gevraagd. Zonder verbinding komen ze alleen
  op het scherm; bij het verbinden worden ze weer door de waarden van de MC-303 vervangen. }
{ Kopieert de instellingen van een part naar een andere (of naar alle andere). Is er verbinding, dan
  worden eerst alle waarden van de bronpart bij de MC-303 opgevraagd en wordt gewacht tot die
  binnen zijn (de wachtrij is leeg en er komt even niets meer binnen, hooguit 6 seconden). }
procedure TMainForm.CopyPartClick(Sender: TObject);
var
  lFrom, lTo, lPart, lCopied, lSkipped, lOne, lSkipOne: Integer;
  lStart, lQuiet: QWord;
  lRx: Integer;
  lText: string;
begin
  if not AskCopyPart(1, lFrom, lTo) then Exit;
  if FChannel.Connected then
  begin
    Screen.Cursor := crHourGlass;
    try
      Editor.RequestPart(lFrom);
      lStart := GetTickCount64;
      lRx := FChannel.RxCount;
      lQuiet := lStart;
      repeat
        Application.ProcessMessages;
        Sleep(5);
        if FChannel.RxCount <> lRx then
        begin
          lRx := FChannel.RxCount;
          lQuiet := GetTickCount64;
        end;
      until (GetTickCount64 - lStart > 6000) or
        ((FChannel.Pending = 0) and (GetTickCount64 - lQuiet > 300) and (GetTickCount64 - lStart > 600));
    finally
      Screen.Cursor := crDefault;
    end;
  end;
  lCopied := 0;
  lSkipped := 0;
  for lPart := 1 to MC303_PARTS do
    if (lPart <> lFrom) and ((lTo = 0) or (lTo = lPart)) then
    begin
      lOne := Editor.CopyPart(lFrom, lPart, lSkipOne);
      if lOne > 0 then Inc(lCopied, lOne);
      lSkipped := lSkipOne;                  // dezelfde bron: hetzelfde aantal onbekend
    end;
  if lTo = 0 then
    lText := Format('Part %d copied to all other parts: %d values each.', [lFrom, lCopied div (MC303_PARTS - 1)])
  else
    lText := Format('Part %d copied to part %d: %d values.', [lFrom, lTo, lCopied]);
  if lSkipped > 0 then
    lText := lText + Format(' %d values of part %d were not known and were not copied', [lSkipped, lFrom]) +
      IfThen(FChannel.Connected, ' (the MC-303 did not answer them).',
      ' (you are not connected: connect first so they can be read).');
  MessageDlg('MC-303 editor', lText, mtInformation, [mbOK], 0);
end;

procedure TMainForm.LoadFileClick(Sender: TObject);
var
  lDialog: TOpenDialog;
  lList: TStringList;
  lId: TMc303ParamId;
  lPart, lValue, lValid, lSkipped, i: Integer;
  lText: string;
begin
  lDialog := TOpenDialog.Create(nil);
  lList := TStringList.Create;
  try
    lDialog.Title := 'Load MC-303 settings';
    lDialog.Filter := cSettingsFilter;
    lDialog.InitialDir := FFilesDir;
    lDialog.Options := lDialog.Options + [ofFileMustExist];
    if not lDialog.Execute then Exit;
    try
      lList.LoadFromFile(lDialog.FileName);
    except
      on E: Exception do
      begin
        MessageDlg('MC-303 editor', 'Could not read the file: ' + E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;
    i := 0;
    while (i < lList.Count) and Mc303IsSettingsComment(lList[i]) do
      Inc(i);
    if (i >= lList.Count) or not Mc303SettingsHeaderOk(lList[i]) then
    begin
      MessageDlg('MC-303 editor', ExtractFileName(lDialog.FileName) + ' is not an MC-303 settings file.',
        mtError, [mbOK], 0);
      Exit;
    end;
    // het aantal geldige waarden, voor de vraag
    lValid := 0;
    for i := 0 to lList.Count - 1 do
      if Mc303ParseSettingsLine(lList[i], lId, lPart, lValue) then
        Inc(lValid);
    if FChannel.Connected then
      lText := Format('Load %d values from %s and send them to the MC-303? This overwrites its current settings.',
        [lValid, ExtractFileName(lDialog.FileName)])
    else
      lText := Format('Load %d values from %s? You are not connected, so they only show on the screen and ' +
        'are replaced again when you connect.', [lValid, ExtractFileName(lDialog.FileName)]);
    if MessageDlg('MC-303 editor', lText, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    Editor.LoadSettings(lList, lSkipped);
    FFilesDir := ExtractFilePath(lDialog.FileName);
    SaveSettings;
    if lSkipped > 0 then
      MessageDlg('MC-303 editor', Format('%d lines of the file were not valid and were skipped.', [lSkipped]),
        mtWarning, [mbOK], 0);
  finally
    lList.Free;
    lDialog.Free;
  end;
end;

procedure TMainForm.LogBarClick(Sender: TObject);
begin
  SetLogOpen(FLogButton.Down);                 // de knop heeft zichzelf al gewisseld
  SaveSettings;
end;

procedure TMainForm.ApplyScale;
const
  cPercent: array[0..2] of Integer = (100, 85, 70);
begin
  if (FScaleBox.ItemIndex < 0) or (FScaleBox.ItemIndex > High(cPercent)) then
    Exit;
  Editor.SetScale(cPercent[FScaleBox.ItemIndex]);
  FitWindow;
end;

{ Vraagt alle bekende parameters op, zodat de knoppen gaan staan zoals de MC-303 staat. De
  systeemparameters een voor een; per part drie reeksen (de Rx. note-schakelaar, de reeks van
  level tot reverb send en de tone modify-reeks), zodat er per part drie berichten nodig zijn in
  plaats van dertien. }
procedure TMainForm.RequestAll;
var
  lId: TMc303ParamId;
  lPart: Integer;
begin
  for lId := Low(TMc303ParamId) to High(TMc303ParamId) do
    if Mc303Params[lId].Scope = msSystem then
    begin
      if lId = mpVoiceReserve10 then
        // de 16 bytes van de voice reserve liggen naast elkaar: een opvraging
        FChannel.RequestData(Mc303Addr(lId), Mc303RangeSize(mpVoiceReserve10, mpVoiceReserve16))
      else if (lId < mpVoiceReserve1) or (lId > mpVoiceReserve16) then
        FChannel.RequestData(Mc303Addr(lId), Mc303ParamSize(lId));
    end;
  for lPart := 1 to MC303_PARTS do
  begin
    // het instrument (2 bytes) en het ontvangstkanaal liggen naast elkaar: een opvraging
    FChannel.RequestData(Mc303Addr(mpToneNumber, lPart), Mc303RangeSize(mpToneNumber, mpRxChannel));
    FChannel.RequestData(Mc303Addr(mpRxNoteMessage, lPart), 1);
    FChannel.RequestData(Mc303Addr(mpPartLevel, lPart), Mc303RangeSize(mpPartLevel, mpReverbSend));
    FChannel.RequestData(Mc303Addr(mpToneVibratoRate, lPart),
      Mc303RangeSize(mpToneVibratoRate, mpToneVibratoDelay));
  end;
end;

procedure TMainForm.ParamChange(Sender: TObject; AId: TMc303ParamId; APart, AValue: Integer);
begin
  if not FChannel.Connected then Exit;
  FChannel.SendData(Mc303Addr(AId, APart), Mc303ParamBytes(AId, AValue));
end;

{ Het frame wil de parameters AFirst..ALast van deel APart weten: een opvraging voor de hele reeks. }
procedure TMainForm.NeedData(Sender: TObject; AFirst, ALast: TMc303ParamId; APart: Integer);
begin
  if not FChannel.Connected then Exit;
  FChannel.RequestData(Mc303Addr(AFirst, APart), Mc303RangeSize(AFirst, ALast));
end;

{ Het frame wil een drum-instelling voor ACount opeenvolgende noten weten (vanaf plek ASlot): een
  opvraging, want de adressen van opeenvolgende noten liggen naast elkaar. }
procedure TMainForm.NeedRange(Sender: TObject; AId: TMc303ParamId; ASlot, ACount: Integer);
begin
  if not FChannel.Connected then Exit;
  FChannel.RequestData(Mc303Addr(AId, ASlot), ACount);
end;

{ Een DT1 kan meerdere naast elkaar liggende bytes bevatten (het antwoord op een reeks): elke
  byte die bij een bekende parameter hoort komt op zijn knop. }
procedure TMainForm.ChannelDt1(Sender: TObject; AAddress: Integer; const AData: TBytes);
var
  lId: TMc303ParamId;
  lPart, lValue, i: Integer;
begin
  for i := 0 to High(AData) do
    if Mc303FindParam(AAddress + i, lId, lPart) and Mc303ReadValue(lId, AData, i, lValue) then
      Editor.SetParam(lId, lPart, lValue);
end;

procedure TMainForm.ChannelMidi(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
begin
  if AOutgoing then
    FLog.Lines.Add('TX ' + HexString(ABytes))
  else
    FLog.Lines.Add('RX ' + HexString(ABytes));
  while FLog.Lines.Count > cMaxLogLines do
    FLog.Lines.Delete(0);
  FLog.SelStart := Length(FLog.Text);
  FLog.SelLength := 0;
end;

procedure TMainForm.TimerTick(Sender: TObject);
begin
  FChannel.Poll(GetTickCount64);
  if GetTickCount64 >= FNextChecks then
  begin
    FNextChecks := GetTickCount64 + 150;
    RefreshChecks;
  end;
  UpdateStatus;
end;

procedure TMainForm.UpdateStatus;
var
  lText: string;
begin
  if FChannel.Connected then
  begin
    lText := 'connected';
    if FChannel.Answered then
      lText := lText + ', MC-303 answers'
    else
      lText := lText + ', no answer yet';
    if FChannel.Pending > 0 then
      lText := lText + Format(', sending (%d left)', [FChannel.Pending]);
  end
  else if FChannel.LastError <> '' then
    lText := 'not connected: ' + FChannel.LastError
  else
    lText := 'not connected';
  if FStatus.Caption <> lText then
    FStatus.Caption := lText;
  FConnect.Down := FChannel.Connected;             // het ledje brandt als er verbonden is
end;

end.
