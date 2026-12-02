unit uMc303Frame;

{$mode objfpc}{$H+}

{ Het scherm van de MC-303-editor als frame, zodat dezelfde editor standalone in een eigen venster
  kan staan en als paneel in de VSR-880. Het frame opent zelf geen MIDI-poorten: wie het host
  geeft straks de verbinding door. }

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls;

type
  TMc303Frame = class(TFrame)
    lblTitle: TLabel;
  end;

implementation

{$R *.lfm}

end.
