unit uMainForm;

{$mode objfpc}{$H+}

{ Het hoofdvenster van de standalone MC-303-editor: alleen een venster om het frame in te zetten. }

interface

uses
  Classes, SysUtils, Forms, Controls, uMc303Frame;

type
  TMainForm = class(TForm)
    Editor: TMc303Frame;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

end.
