#!/bin/bash
# Maakt src/uMc303Drums.pas uit docs\rhythm-sets.txt (een regel per noot: noot|Mute-groep|12 namen).
# Pas de tekst aan en draai dit script opnieuw; pas de unit niet met de hand aan.
# Gebruik (vanuit de projectmap, bijvoorbeeld in Git Bash):  bash tools/make_drums.sh
set -e
cd "$(dirname "$0")/.."
IN=docs/rhythm-sets.txt
OUT=src/uMc303Drums.pas
{
cat <<'EOF'
unit uMc303Drums;

{$mode objfpc}{$H+}

{ De namen van de geluiden van de ritmesets van de MC-303: per ritmeset en per noot (11 t/m 119) wat
  die noot speelt, en bij elke noot de groep van de Mute-kolom (welke PART-knop hem dempt: SD, CLP, BD,
  TOM/PERC, HH, CYM, HIT of OTHERS). Overgenomen uit de Rhythm set list (blz. 90-93) van de Owner's
  Manual, zie docs\rhythm-sets.md. De bron staat in docs\rhythm-sets.txt (een regel per noot) en deze
  unit is er met een script uit gemaakt: pas de tekst aan, niet deze unit.

  De sets staan in dezelfde volgorde als Mc303RhythmSets (uMc303Tones): TR909, TR808&Elec., CR78&TR606,
  Jazz, Brush, Jungle, House, Techno 1, 2 en 3, Abstract en HipHop. Noot 119 heeft geen geluid. }

interface

const
  MC303_DRUM_FIRST_NOTE = 11;
  MC303_DRUM_LAST_NOTE = 119;

{ De naam van het geluid van noot ANote (11..119) in ritmeset ASet (0..11, zie Mc303RhythmSets), of
  '' als de noot geen geluid heeft of buiten het bereik valt. }
function Mc303DrumSoundName(ASet, ANote: Integer): string;
{ De Mute-groep van de noot (SD, CLP, BD, TOM/PERC, HH, CYM, HIT of OTHERS), of '' buiten het bereik. }
function Mc303DrumGroupName(ANote: Integer): string;
{ De plek (0..11) in Mc303RhythmSets van het programmanummer APc (1..128) van een ritmeset, of -1 als
  er geen ritmeset met dat nummer is. }
function Mc303RhythmSetIndex(APc: Integer): Integer;

implementation

uses
  uMc303Tones;

const
  cGroups: array[0..7] of string = ('SD', 'CLP', 'BD', 'TOM/PERC', 'HH', 'CYM', 'HIT', 'OTHERS');

EOF
awk -F'|' 'BEGIN{ split("SD CLP BD TOM/PERC HH CYM HIT OTHERS", g, " "); for(i=1;i<=8;i++) idx[g[i]]=i-1 }
 { grp[$1]=idx[$2] }
 END { printf "  cGroup: array[%d..%d] of Byte = (", 11, 119; for(n=11;n<=119;n++){ printf "%s%d", (n>11?", ":""), grp[n]; if ((n-10)%24==0 && n<119) printf "\n    " } print ");\n" }' $IN
for s in $(seq 0 11); do
  col=$((s+3))
  awk -F'|' -v col=$col -v s=$s 'BEGIN { printf "  cSet%d: array[11..119] of string = (\n", s }
   { gsub(/\x27/, "\x27\x27", $col); printf "    \x27%s\x27%s\n", $col, ($1==119 ? "" : ",") }
   END { print "  );\n" }' $IN
done
cat <<'EOF'
function Mc303DrumSoundName(ASet, ANote: Integer): string;
begin
  Result := '';
  if (ANote < MC303_DRUM_FIRST_NOTE) or (ANote > MC303_DRUM_LAST_NOTE) then Exit;
  case ASet of
    0: Result := cSet0[ANote];
    1: Result := cSet1[ANote];
    2: Result := cSet2[ANote];
    3: Result := cSet3[ANote];
    4: Result := cSet4[ANote];
    5: Result := cSet5[ANote];
    6: Result := cSet6[ANote];
    7: Result := cSet7[ANote];
    8: Result := cSet8[ANote];
    9: Result := cSet9[ANote];
    10: Result := cSet10[ANote];
    11: Result := cSet11[ANote];
  end;
end;

function Mc303DrumGroupName(ANote: Integer): string;
begin
  if (ANote < MC303_DRUM_FIRST_NOTE) or (ANote > MC303_DRUM_LAST_NOTE) then
    Result := ''
  else
    Result := cGroups[cGroup[ANote]];
end;

function Mc303RhythmSetIndex(APc: Integer): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := Low(Mc303RhythmSets) to High(Mc303RhythmSets) do
    if Mc303RhythmSets[i].Pc = APc then
      Exit(i);
end;

end.
EOF
} > "$OUT"
echo "gemaakt: $OUT"
