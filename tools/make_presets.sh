#!/bin/bash
# Maakt src/uMc303Patterns.pas uit de tekstbestanden in docs\ (preset-patterns.txt, preset-phrases.txt en
# arpeggio-styles.txt). Pas de tekst aan en draai dit script opnieuw; pas de unit niet met de hand aan.
# Gebruik (vanuit de projectmap, bijvoorbeeld in Git Bash):  bash tools/make_presets.sh
set -e
cd "$(dirname "$0")/.."
OUT=src/uMc303Patterns.pas
q() { sed "s/'/''/g"; }
NP=$(grep -vc '^#' docs/preset-patterns.txt)
NH=$(grep -vc '^#' docs/preset-phrases.txt)
NA=$(grep -vc '^#' docs/arpeggio-styles.txt)
{
cat <<EOF
unit uMc303Patterns;

{\$mode objfpc}{\$H+}

{ Naslag: de Preset pattern list (blz. 94-95), de lijst met preset phrases (blz. 95-97) en de Arpeggio
  style list (blz. 98) uit de Owner's Manual van de MC-303. Dit is alleen een lijst om in te kijken: de
  patronen, songs en de arpeggiator werken alleen in de Normal-modus en de MC-303 heeft er (voor zover
  in de Roland-notities te vinden) geen SysEx-adressen voor, dus er is hier geen MIDI mee. De bron
  staat in docs\preset-patterns.txt, docs\preset-phrases.txt en docs\arpeggio-styles.txt; deze unit is er
  met tools\make_presets.sh uit gemaakt: pas de tekst aan, niet deze unit. }

interface

const
  MC303_PRESET_PATTERNS = $NP;
  MC303_PRESET_PHRASES = $NH;
  MC303_ARPEGGIO_STYLES = $NA;

type
  TMc303PresetPattern = record
    No: string;                          // A-01 .. C-33
    Tempo: string;                       // BPM, bijvoorbeeld '147.0'
    Measures: Integer;
    Name: string;
    Author: string;
  end;

  TMc303PresetPhrase = record
    No: string;                          // E-01 .. i-11
    Category: string;
    PhraseType: string;
    Measures: Integer;
  end;

  TMc303ArpeggioStyle = record
    Style: string;
    Motif: string;                       // met de sterretjes van de handleiding (*1 .. *7)
    Beat: string;                        // beat pattern
    Accent: string;                      // accent rate
    Shuffle: string;                     // shuffle rate
  end;

{ De motieven die een stijl toelaat, uitgeschreven: de sterretjes (*1 .. *7) van de handleiding worden de
  lijst die erbij hoort. Een motief zonder sterretje blijft zoals het er staat. }
function Mc303ArpeggioMotifText(const AMotif: string): string;

const
EOF
echo "  Mc303PresetPatterns: array[0..MC303_PRESET_PATTERNS - 1] of TMc303PresetPattern = ("
grep -v '^#' docs/preset-patterns.txt | awk -F'|' -v n=$NP '{ gsub(/\x27/, "\x27\x27"); printf "    (No: \x27%s\x27; Tempo: \x27%s\x27; Measures: %d; Name: \x27%s\x27; Author: \x27%s\x27)%s\n", $1, $2, $3, $4, $5, (NR<n ? "," : "") }'
echo "  );"
echo
echo "  Mc303PresetPhrases: array[0..MC303_PRESET_PHRASES - 1] of TMc303PresetPhrase = ("
grep -v '^#' docs/preset-phrases.txt | awk -F'|' -v n=$NH '{ gsub(/\x27/, "\x27\x27"); printf "    (No: \x27%s\x27; Category: \x27%s\x27; PhraseType: \x27%s\x27; Measures: %d)%s\n", $1, $2, $3, $4, (NR<n ? "," : "") }'
echo "  );"
echo
echo "  Mc303ArpeggioStyles: array[0..MC303_ARPEGGIO_STYLES - 1] of TMc303ArpeggioStyle = ("
grep -v '^#' docs/arpeggio-styles.txt | awk -F'|' -v n=$NA '{ gsub(/\x27/, "\x27\x27"); printf "    (Style: \x27%s\x27; Motif: \x27%s\x27; Beat: \x27%s\x27; Accent: \x27%s\x27; Shuffle: \x27%s\x27)%s\n", $1, $2, $3, $4, $5, (NR<n ? "," : "") }'
echo "  );"
cat <<'EOF'

implementation

uses
  SysUtils;

const
  cAllNote = 'all values can be specified';

function Mc303ArpeggioMotifText(const AMotif: string): string;
begin
  Result := AMotif;
  if AMotif = 'all' then
    Result := cAllNote
  else if AMotif = 'all (*1)' then
    Result := 'all, except CHORD and BASS+CHORD 1-5'
  else if AMotif = '*2' then
    Result := 'SINGLE UP, SINGLE DOWN, SINGLE UP&DOWN, SINGLE RANDOM, DUAL UP, DUAL DOWN, ' +
      'DUAL UP&DOWN, DUAL RANDOM, NOTE ORDER'
  else if AMotif = '*3' then
    Result := 'BASS+CHORD 4, BASS+CHORD 5'
  else if AMotif = '*4' then
    Result := 'BASS+CHORD 2, BASS+UP 2, BASS+RANDOM 2, TOP+UP 2'
  else if AMotif = '*5' then
    Result := 'SINGLE UP, SINGLE DOWN, SINGLE UP&DOWN, GLISSANDO'
  else if AMotif = '*6' then
    Result := 'SINGLE, DUAL, NOTE ORDER, GLISSANDO'
  else if AMotif = '*7' then
    Result := 'SINGLE RANDOM, DUAL RANDOM, BASS+RANDOM 1-3';
end;

end.
EOF
} > "$OUT"
echo "gemaakt: $OUT ($NP patronen, $NH phrases, $NA arpeggio-stijlen)"
