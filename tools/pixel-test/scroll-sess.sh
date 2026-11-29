export PATH=/c/Users/A023985/tools/platform-tools:/c/Users/A023985/tools/ffmpeg-master-latest-win64-gpl/bin:/c/Users/A023985/tools/jdk-17.0.20.1+1/bin:$PATH
export MSYS_NO_PATHCONV=1
. /c/Users/A023985/NoShorts/tools/pixel-test/leon.sh >/dev/null 2>&1
cd /c/Users/A023985/ptest
# ser NAME LEN "y1 y2 ms pause" ...: Aufnahme mit mehreren Wischern (x=120), danach Trk-Auswertung (WHO)
ser() { local n=$1 len=$2; shift 2; ytfront || return 1; recstart $len; sleep 0.6; : > rec/$n.mk
  for s in "$@"; do set -- $s; echo "SW $1 $2 $3" >> rec/$n.mk; adb shell input swipe 120 $1 120 $2 $3; sleep $4; done
  recpull $n >/dev/null; java jt/Trk.java rec/$n.mp4 rec/$n.trk; echo "$n: $(wc -l < rec/$n.trk) Bilder"; }
# seg NAME: Abschnitte mit Listenbewegung (Start-Bild, Dauer, Weg) und was die Leiste dabei tut
seg() { awk 'NR>1{ mv=($3!=0); if(mv && !on){on=1; s=$1; st=$2; w=0} if(on){w+=$3; if(!mv) q++; else q=0; if(q>=4){printf "Bewegung ab Bild %d (t=%.0f) bis %d, Weg %d px\n", s, st, $1-4, w; on=0; q=0}} }' rec/$1.trk; }
# win NAME A B: Zeilen A..B der Auswertung
win() { awk -v a=$2 -v b=$3 'NR>1 && $1>=a && $1<=b' rec/$1.trk; }
# show NAME START [VOR] [NACH]: Bilder um START, Zeit relativ zu START
show() { awk -v s=$2 -v a=${3:-3} -v b=${4:-14} 'NR>1 && $1==s {t0=$2} NR>1 && $1>=s-a && $1<=s+b {L[$1]=$0; T[$1]=$2} END{for(i=s-a;i<=s+b;i++) if(i in L){split(L[i],f," "); printf "%4d %+6.0f %5s | %s %s %s | %s %s %s\n", i, T[i]-t0, f[3], f[6], f[7], f[8], f[10], f[11], f[12]}}' rec/$1.trk; }
# Standard-Reihe (immer gleich): D=runter (Finger hoch), U=hoch
STD=("1700 900 120 1.8" "900 1300 90 1.8" "1700 1100 430 1.8" "900 1350 375 1.8" "1700 1100 300 1.8" "900 1350 310 1.8" "1700 1100 500 1.8" "900 1350 450 1.8" "1700 900 800 1.8" "900 1350 225 1.8" "1500 1350 60 1.8" "1000 1150 60 1.8" "1700 900 120 1.8")
deep() { for i in 1 2 3 4 5 6; do adb shell input swipe 120 1800 120 700 100; sleep 0.9; done; sleep 1; }
# stdser NAME [WHO]: Standard-Reihe aufnehmen; dazu zweite Auswertung "echte sichtbar?" (rec/NAME.real)
stdser() { local n=$1; ytfront || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; ser $n 48 "${STD[@]}"; adb shell 'setprop log.tag.FShortsTrace INFO'
  [ "${2:-real}" != real ] && { WHO=$2 java jt/Trk.java rec/$n.mp4 rec/$n.trk; WHO=real NOMOT=1 java jt/Trk.java rec/$n.mp4 rec/$n.real; } ; true; }
STD=("1700 700 120 1.8" "900 1300 90 2" "1700 700 120 1.8" "900 1350 310 2" "1700 700 120 1.8" "900 1350 375 2" "1700 700 120 1.8" "900 1350 450 2" "1700 700 120 1.8" "1000 1150 60 2"
     "900 1150 140 1.8" "1700 1100 430 2" "900 1150 140 1.8" "1700 1100 500 2" "900 1150 140 1.8" "1700 900 800 2" "900 1150 140 1.8" "1700 1100 300 2" "900 1150 140 1.8" "1500 1350 60 2")
STDN=("Dschnell" "U4.4" "Dschnell" "U1.45" "Dschnell" "U1.2" "Dschnell" "U1.0" "Dschnell" "Uruck" "U1.8" "D1.4" "U1.8" "D1.2" "U1.8" "D1.0" "U1.8" "D2.0" "U1.8" "Dflick")
stdser() { local n=$1; ytfront || return 1; deep; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; ser $n 70 "${STD[@]}"; adb shell 'setprop log.tag.FShortsTrace INFO'
  [ "${2:-real}" != real ] && { WHO=$2 java jt/Trk.java rec/$n.mp4 rec/$n.trk; WHO=real NOMOT=1 java jt/Trk.java rec/$n.mp4 rec/$n.real; } ; true; }
# segs NAME: Wischer im Video finden (Bewegung nach >=6 Bildern Ruhe), mit Namen aus STDN
segs() { awk 'NR>1 { if($3!=0){ if(q>=6 || !seen){ printf "%d %.0f\n", $1, $2; seen=1 } q=0 } else q++ }' rec/$1.trk > rec/$1.seg; paste -d' ' rec/$1.seg <(printf "%s\n" "${STDN[@]}") | head -${#STDN[@]}; }
STDU=("1700 700 120 1.8" "900 1300 90 2" "1700 700 120 1.8" "900 1350 310 2" "1700 700 120 1.8" "900 1350 375 2" "1700 700 120 1.8" "900 1350 450 2" "1700 700 120 1.8" "1000 1150 60 2")
STDUN=("Dschnell" "U4.4" "Dschnell" "U1.45" "Dschnell" "U1.2" "Dschnell" "U1.0" "Dschnell" "Uruck")
STDD=("1700 700 120 1.8" "900 1150 140 1.8" "1700 1100 430 2" "900 1150 140 1.8" "1700 1100 500 2" "900 1150 140 1.8" "1700 900 800 2" "900 1150 140 1.8" "1700 1100 300 2" "900 1150 140 1.8" "1500 1350 60 2")
STDDN=("Dschnell" "U1.8" "D1.4" "U1.8" "D1.2" "U1.8" "D1.0" "U1.8" "D2.0" "U1.8" "Dflick")
# std2 NAME WHO: beide Teile (NAME_u, NAME_d) aufnehmen und auswerten
std2() { local n=$1 w=${2:-real} p; for p in u d; do ytfront || return 1; deep; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live ${n}_$p
    if [ $p = u ]; then ser ${n}_$p 45 "${STDU[@]}"; else ser ${n}_$p 45 "${STDD[@]}"; fi; adb shell 'setprop log.tag.FShortsTrace INFO'
    [ "$w" != real ] && { WHO=$w java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.trk; WHO=real NOMOT=1 java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.real; }; done; true; }
segs() { local nm; case $1 in *_u) nm=("${STDUN[@]}");; *_d) nm=("${STDDN[@]}");; *) nm=("${STDN[@]}");; esac
  awk 'NR>1 { if($3!=0){ if(q>=6 || !seen){ printf "%d %.0f\n", $1, $2; seen=1 } q=0 } else q++ }' rec/$1.trk > rec/$1.seg; paste -d' ' rec/$1.seg <(printf "%s\n" "${nm[@]}") | head -${#nm[@]}; }
# mseg NAME: Bewegungs-Abschnitte (Pause >= 150 ms) mit Weg und grösstem Schritt
mseg() { awk 'NR>1 { if($3!=0){ if(!on || $2-lt>150){ if(on) printf "%d t=%.0f Weg %d max %d\n", s, st, w, mx; on=1; s=$1; st=$2; w=0; mx=0 } w+=$3; a=($3<0?-$3:$3); if(a>mx)mx=a; lt=$2 } } END{ if(on) printf "%d t=%.0f Weg %d max %d\n", s, st, w, mx }' rec/$1.trk; }
# totop: Startseite ganz nach oben (mehrere schnelle Hochwischer), dann 2 schnelle Runterwischer (mässig tief)
totop() { local i; for i in 1 2 3 4 5 6 7 8; do adb shell input swipe 120 800 120 1800 80; sleep 0.7; done; sleep 1; onfeed || { echo "NICHT OBEN"; }; adb shell input swipe 120 1800 120 700 100; sleep 1.2; adb shell input swipe 120 1800 120 700 100; sleep 2.5; }
STDU=("1700 1150 180 1.8" "900 1300 90 2" "1700 1150 180 1.8" "900 1350 310 2" "1700 1150 180 1.8" "900 1350 375 2" "1700 1150 180 1.8" "900 1350 450 2" "1700 1150 180 1.8" "1000 1150 60 2")
std2() { local n=$1 w=${2:-real} p; for p in u d; do ytfront || return 1; totop; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live ${n}_$p
    if [ $p = u ]; then ser ${n}_$p 45 "${STDU[@]}"; else ser ${n}_$p 45 "${STDD[@]}"; fi; adb shell 'setprop log.tag.FShortsTrace INFO'
    [ "$w" != real ] && { WHO=$w java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.trk; WHO=real NOMOT=1 java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.real; }; done; true; }
# cmpf REAL.trk OURS.trk STARTREAL STARTOURS [N]: Bild für Bild ab Listenbewegung: echte (Plus-Mitte-Versatz/Grösse) | unsere (Fläche, Plus)
cmpf() { awk -v sr=$3 -v so=$4 -v N=${5:-16} '
 function pc(s,  a){ if(s=="-") return "-"; split(s,a,"-"); return (a[1]+a[2])/2 }
 FNR==1{f++; next}
 f==1 && $1>=sr && $1<sr+N+40 { i=$1-sr; if(i==0)t0=$2; XT[i]=$2-t0; XP[i]=$10; XW[i]=$11; XA[i]=$6 }
 f==2 && $1>=so && $1<so+N+40 { j=$1-so; if(j==0)u0=$2; OT[j]=$2-u0; OP[j]=$10; OW[j]=$11; OB[j]=$14; OA[j]=$6 }
 END{ printf "  ms | echt: Plus-Versatz Grösse | unsere: Fläche-Versatz Plus-Versatz Grösse\n";
  for(k=0;k<N;k++){ r=(XP[k]=="-"||XP[k]=="")?"   weg      ":sprintf("%+5.1f %4.2f   ", pc(XP[k])-2309, XW[k]/63);
    o=(OP[k]=="-"||OP[k]=="")?"   -":sprintf("%+5.1f %4.2f", pc(OP[k])-2289.5, OW[k]/58);
    b=(OB[k]=="-"||OB[k]=="")?"  -":sprintf("%+4d", OB[k]-2212);
    printf "%4.0f/%4.0f | %s | %s %s\n", XT[k], OT[k], r, b, o } }' rec/$1 rec/$2; }
# quick NAME: kurze Reihe (schnell runter, schnell hoch, D1.4, U1.45) mit unsichtbarer eigener Leiste
QUICK=("1700 1150 180 1.8" "900 1300 90 2" "1700 1100 430 2" "900 1350 310 2")
quick() { local n=$1; ytfront || return 1; adb shell 'setprop log.tag.FShortsGhost VERBOSE'; sleep 0.6; live $n; ser $n 20 "${QUICK[@]}"; adb shell 'setprop log.tag.FShortsGhost INFO'; mseg $n; awk 'NR>1 { v=($6!="-")?1:0; if(NR==2||v!=pv){printf "Bild %d t=%.0f echte %s\n", $1, $2, v?"DA":"weg"} pv=v }' rec/$n.trk; }
# segstarts NAME: Startbilder der Wischer (Bewegung nach >=150 ms Ruhe)
segstarts() { awk 'NR>1 { if($3!=0){ if(!on || $2-lt>150){ print $1; on=1 } lt=$2 } }' rec/$1.trk; }
# evr NAME START: echte (Ghost-Aufnahme) bei Wischer ab START: "weg ab +X ms (fertig +Y)" oder "kommt ab +X ms" oder "bleibt"
evr() { awk -v s=$2 'NR>1 && $1>=s-1 && $1<s+40 { if($1==s-1){vis=($10!="-"); next} if($1==s)t0=$2; t=$2-t0
   if(vis){ split($10,a,"-"); c=(a[1]+a[2])/2; if(!h && ($10=="-" || c-2309>=1)){h=1; ht=t} if(h && $10=="-" && !g){g=1; gt=t} }
   else { if(!h && $10!="-" && $11>20){h=1; ht=t} } }
   END{ if(vis) printf "%s", h?sprintf("weg ab %+d ms (weg %+d)", ht, gt):"bleibt"; else printf "%s", h?sprintf("kommt ab %+d ms", ht):"bleibt weg" }' rec/$1.trk; }
# evo NAME START: unsere (klassisch) bei Wischer ab START: Fläche (Oberkante 2212 = Ruhe)
evo() { awk -v s=$2 'NR>1 && $1>=s-1 && $1<s+40 { b=$14; if($1==s-1){vis=(b=="2212"); next} if($1==s)t0=$2; t=$2-t0
   if(vis){ if(!h && b!="2212"){h=1; ht=t} } else { if(!h && b!="-" && b+0>=2212 && b+0<2400 && $10!="-"){h=1; ht=t} } }
   END{ if(vis) printf "%s", h?sprintf("weg ab %+d ms", ht):"bleibt"; else printf "%s", h?sprintf("kommt ab %+d ms", ht):"bleibt weg" }' rec/$1.trk; }
# leak NAME: Bilder, in denen das echte Profilbild (x=945) in unserer Aufnahme zu sehen ist
leak() { awk 'NR>1 && $6!="-" {c++; l=l" "$1} END{print (c+0) " Bilder mit echtem Profilbild" (c?":"substr(l,1,200):"")}' rec/$1.real; }
# summ GHOST OURS (Teile, z. B. sG_u sN_u): pro Wischer echte vs. unsere
summ() { local g=($(segstarts $1)) o=($(segstarts $2)) nm i; case $1 in *_u) nm=("${STDUN[@]}");; *) nm=("${STDDN[@]}");; esac
  for ((i=0;i<${#nm[@]};i++)); do printf "%-9s echt: %-28s | unsere: %s\n" "${nm[$i]}" "$(evr $1 ${g[$i]:-0})" "$(evo $2 ${o[$i]:-0})"; done; echo "$2: $(leak $2)"; }
segstarts() { awk 'function fl(){ if(on && n>=3 && (w>80||w<-80)) print s } NR>1 { if($3!=0){ if(!on || $2-lt>150){ fl(); on=1; s=$1; n=0; w=0 } n++; w+=$3; lt=$2 } } END{ fl() }' rec/$1.trk; }
# ev NAME START REST: Profilbild (Spalte 6) bei Wischer ab START. REST = Oberkante in Ruhe (echt 2274, unsere klassisch 2248)
ev() { awk -v s=$2 -v R=$3 'NR>1 && $1>=s-1 && $1<s+45 { split($6,a,"-"); top=($6=="-")?-1:a[1]; if($1==s-1){vis=(top>=R-1 && top<=R+1); next} if($1==s)t0=$2; t=$2-t0
   if(vis){ if(!h && (top<0 || top>=R+2)){h=1; ht=t} if(h && top<0 && !g){g=1; gt=t} }
   else { if(!h && top>0 && $7>=40){h=1; ht=t} if(h && !g && top>=R-1 && top<=R+1){g=1; gt=t} } }
   END{ if(vis) printf "%s", h?sprintf("weg ab %+4d ms, weg %+4d", ht, gt):"bleibt"; else printf "%s", h?sprintf("kommt ab %+4d ms, oben %+4d", ht, gt):"bleibt weg" }' rec/$1.trk; }
summ() { local g=($(segstarts $1)) o=($(segstarts $2)) nm i; case $1 in *_u) nm=("${STDUN[@]}");; *) nm=("${STDDN[@]}");; esac
  for ((i=0;i<${#nm[@]};i++)); do printf "%-9s echt: %-30s | unsere: %s\n" "${nm[$i]}" "$(ev $1 ${g[$i]:-0} 2274)" "$(ev $2 ${o[$i]:-0} ${OREST:-2248})"; done; echo "$2: $(leak $2)"; }
totop() { local i; for i in 1 2 3 4 5 6 7 8; do adb shell input swipe 120 800 120 1800 80; sleep 0.7; done; sleep 1; onfeed || { echo "NICHT OBEN AUF DER STARTSEITE - Abbruch"; return 1; }; adb shell input swipe 120 1800 120 700 100; sleep 1.2; adb shell input swipe 120 1800 120 700 100; sleep 2.5; }
std2() { local n=$1 w=${2:-real} p; for p in u d; do ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live ${n}_$p
    if [ $p = u ]; then ser ${n}_$p 45 "${STDU[@]}"; else ser ${n}_$p 45 "${STDD[@]}"; fi; adb shell 'setprop log.tag.FShortsTrace INFO'
    [ "$w" != real ] && { WHO=$w java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.trk; WHO=real NOMOT=1 java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.real; }; done; true; }
# Sonderfälle mit Einzel-Ereignissen (je ~75 ms Abstand): mev "DOWN y" "MOVE y" ... "UP y" (x=120)
mev() { local c="" s; for s in "$@"; do set -- $s; c="$c input motionevent $1 120 $2;"; done; adb shell "$c"; }
# spec NAME: X1 runter dann sofort hoch, X2 hoch dann sofort runter, X3 Finger bleibt liegen, X4 langsam bis ganz oben
SPECN=("Dschnell" "X1 runter->hoch" "Dschnell" "X2 hoch->runter" "U1.8" "X3 Finger bleibt" "Dschnell" "X4 langsam bis oben")
spec() { local n=$1; ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; recstart 40; sleep 0.6; : > rec/$n.mk
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1500" "MOVE 1300" "MOVE 1150" "MOVE 1300" "MOVE 1500" "MOVE 1650" "UP 1650"; sleep 2.2
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1200" "MOVE 1400" "MOVE 1500" "MOVE 1350" "MOVE 1150" "MOVE 1000" "UP 1000"; sleep 2.2
  adb shell input swipe 120 900 120 1150 140; sleep 2
  mev "DOWN 1600" "MOVE 1450" "MOVE 1300" "MOVE 1290"; sleep 1.5; mev "MOVE 1290" "UP 1290"; sleep 2
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  adb shell input swipe 120 900 120 1700 1600; sleep 1; adb shell input swipe 120 900 120 1700 1600; sleep 1; adb shell input swipe 120 900 120 1700 1600; sleep 2.5
  recpull $n >/dev/null; adb shell 'setprop log.tag.FShortsTrace INFO'; java jt/Trk.java rec/$n.mp4 rec/$n.trk; echo "$n: $(wc -l < rec/$n.trk) Bilder"; }
SPECN=("Dschnell" "X1 runter->hoch" "Dschnell" "X2 hoch->runter" "U1.8" "X3 Finger bleibt")
spec() { local n=$1; ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; recstart 30; sleep 0.6; : > rec/$n.mk
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1500" "MOVE 1300" "MOVE 1150" "MOVE 1300" "MOVE 1500" "MOVE 1650" "UP 1650"; sleep 2.2
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1200" "MOVE 1400" "MOVE 1500" "MOVE 1350" "MOVE 1150" "MOVE 1000" "UP 1000"; sleep 2.2
  adb shell input swipe 120 900 120 1150 140; sleep 2
  mev "DOWN 1600" "MOVE 1450" "MOVE 1300" "MOVE 1290"; sleep 1.5; mev "MOVE 1290" "UP 1290"; sleep 2
  recpull $n >/dev/null; adb shell 'setprop log.tag.FShortsTrace INFO'; java jt/Trk.java rec/$n.mp4 rec/$n.trk; echo "$n: $(wc -l < rec/$n.trk) Bilder"; }
# x4 NAME: von ganz oben kurz wegflicken (Leiste weg), dann langsam (0,5 px/ms) hochziehen bis die Liste oben anstösst
x4() { local n=$1; ytfront || return 1; for i in 1 2 3 4 5 6; do adb shell input swipe 120 800 120 1800 80; sleep 0.7; done; sleep 1; onfeed || { echo "NICHT OBEN"; return 1; }
  adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; recstart 16; sleep 0.6; adb shell input swipe 120 1500 120 1300 50; sleep 2.5
  adb shell input swipe 120 900 120 1700 1600; sleep 0.8; adb shell input swipe 120 900 120 1700 1600; sleep 0.8; adb shell input swipe 120 900 120 1700 1600; sleep 2.5
  recpull $n >/dev/null; adb shell 'setprop log.tag.FShortsTrace INFO'; java jt/Trk.java rec/$n.mp4 rec/$n.trk; echo "$n: $(wc -l < rec/$n.trk) Bilder"; }
leak() { awk 'NR>1 && $6!="-" && $7>=40 {c++; l=l" "$1} END{print (c+0) " Bilder mit echtem Profilbild" (c?":"substr(l,1,300):"")}' rec/$1.real; }
# summo GHOST OURS OFF: wie summ, Abschnitte der eigenen Aufnahme um OFF verschoben (Rest einer Bewegung am Anfang)
summo() { local g=($(segstarts $1)) o=($(segstarts $2)) nm i; case $1 in *_u) nm=("${STDUN[@]}");; *) nm=("${STDDN[@]}");; esac
  for ((i=0;i<${#nm[@]};i++)); do printf "%-9s echt: %-30s | unsere: %s\n" "${nm[$i]}" "$(ev $1 ${g[$i]:-0} 2274)" "$(ev $2 ${o[$((i+$3))]:-0} ${OREST:-2248})"; done; echo "$2: $(leak $2)"; }
# leak NAME: echtes Profilbild (x=945) in unserer Aufnahme: rund (Höhe ≥ 0,6·Breite) oder oben abgedeckt mit Unterkante 2338–2352
leak() { awk 'NR>1 && $6!="-" && $7>=40 { split($6,a,"-"); h=a[2]-a[1]; if (h >= 0.6*$7 || (a[2]>=2338 && a[2]<=2352)) {c++; l=l" "$1} } END{print (c+0) " Bilder mit echtem Profilbild" (c?":"substr(l,1,300):"")}' rec/$1.real; }
# std1 NAME u|d [WHO]: nur ein Teil der Standard-Reihe
std1() { local n=$1 p=$2 w=${3:-classic}; ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live ${n}_$p
  if [ $p = u ]; then ser ${n}_$p 45 "${STDU[@]}"; else ser ${n}_$p 45 "${STDD[@]}"; fi; adb shell 'setprop log.tag.FShortsTrace INFO'
  [ "$w" != real ] && { WHO=$w java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.trk; WHO=real NOMOT=1 java jt/Trk.java rec/${n}_$p.mp4 rec/${n}_$p.real; }; true; }
SPECN=("U1.8" "X1 runter->sofort hoch" "Dschnell" "X2 hoch->sofort runter" "U1.8" "X3 Finger bleibt")
spec() { local n=$1; ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; recstart 30; sleep 0.6; : > rec/$n.mk
  adb shell input swipe 120 900 120 1150 140; sleep 2
  mev "DOWN 1500" "MOVE 1300" "MOVE 1450" "MOVE 1650" "UP 1650"; sleep 2.2
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1200" "MOVE 1400" "MOVE 1420" "MOVE 1260" "MOVE 1100" "UP 1100"; sleep 2.2
  adb shell input swipe 120 900 120 1150 140; sleep 2
  mev "DOWN 1600" "MOVE 1450" "MOVE 1300" "MOVE 1290"; sleep 1.5; mev "MOVE 1290" "UP 1290"; sleep 2
  recpull $n >/dev/null; adb shell 'setprop log.tag.FShortsTrace INFO'; java jt/Trk.java rec/$n.mp4 rec/$n.trk; echo "$n: $(wc -l < rec/$n.trk) Bilder"; }
# fr NAME START [N] [WHO-Spalte]: kompakt Bild(+ms) dy Profilbild
fr() { awk -v s=$2 -v N=${3:-24} 'NR>1 && $1>=s-1 && $1<=s+N {if($1==s)t0=$2; printf "%d(%+.0f)%d:%s ", $1, $2-t0, $3, $6}' rec/$1.trk | fold -w 230; echo; }
spec() { local n=$1; ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; recstart 30; sleep 0.6; : > rec/$n.mk
  adb shell input swipe 120 900 120 1150 140; sleep 2
  mev "DOWN 1500" "MOVE 1475" "MOVE 1275" "MOVE 1425" "MOVE 1625" "UP 1625"; sleep 2.2
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1200" "MOVE 1225" "MOVE 1425" "MOVE 1435" "MOVE 1275" "MOVE 1100" "UP 1100"; sleep 2.2
  adb shell input swipe 120 900 120 1150 140; sleep 2
  mev "DOWN 1600" "MOVE 1575" "MOVE 1425" "MOVE 1300" "MOVE 1290"; sleep 1.5; mev "MOVE 1290" "UP 1290"; sleep 2
  recpull $n >/dev/null; adb shell 'setprop log.tag.FShortsTrace INFO'; java jt/Trk.java rec/$n.mp4 rec/$n.trk; echo "$n: $(wc -l < rec/$n.trk) Bilder"; }
# home2: sicher zur Startseite: nur tippen, wenn unsere Leiste zweimal im Abstand von 1 s sicher steht
home2() { local i; for i in 1 2 3; do onfeed && return 0; ytfront || return 1; barshow >/dev/null; sleep 1.2; barok && { sleep 1; barok && { bartap 135 >/dev/null; sleep 2.5; }; }; done; onfeed; }
# x2b NAME: Hoch in 60-px-Schritten (~75 ms), dann runter in 60-px-Schritten, gleiche Berührung (Leiste vorher weg)
x2b() { local n=$1; ytfront || return 1; totop || return 1; adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; recstart 12; sleep 0.6
  adb shell input swipe 120 1700 120 1150 180; sleep 2
  mev "DOWN 1200" "MOVE 1225" "MOVE 1285" "MOVE 1345" "MOVE 1405" "MOVE 1465" "MOVE 1405" "MOVE 1345" "MOVE 1285" "MOVE 1225" "UP 1225"; sleep 3
  recpull $n >/dev/null; adb shell 'setprop log.tag.FShortsTrace INFO'; WHO=${WHO:-real} java jt/Trk.java rec/$n.mp4 rec/$n.trk; s=($(segstarts $n)); fr $n ${s[1]:-0} 40; }
QUICK=("1700 1150 180 1.8" "900 1300 90 2" "1700 1100 430 2" "900 1350 310 2" "1700 1150 180 1.8" "900 1350 225 2")
QUICKN=("Dschnell" "U4.4" "D1.4" "U1.45" "Dschnell" "U2.0")
# quickO NAME: dieselbe kurze Reihe mit unserer Leiste (Auswertung klassisch + echte)
quickO() { local n=$1; ytfront || return 1; live $n; ser $n 22 "${QUICK[@]}"; WHO=${2:-classic} java jt/Trk.java rec/$n.mp4 rec/$n.trk; WHO=real NOMOT=1 java jt/Trk.java rec/$n.mp4 rec/$n.real; }
# qsumm GHOST OURS: wie summ für die kurze Reihe
qsumm() { local g=($(segstarts $1)) o=($(segstarts $2)) i; for ((i=0;i<${#QUICKN[@]};i++)); do printf "%-9s echt: %-30s | unsere: %s\n" "${QUICKN[$i]}" "$(ev $1 ${g[$i]:-0} 2274)" "$(ev $2 ${o[$i]:-0} ${OREST:-2248})"; done; echo "$2: $(leak $2)"; }
STDD=("1700 1150 180 1.8" "900 1150 140 1.8" "1700 1100 430 2" "900 1150 140 1.8" "1700 1100 500 2" "900 1150 140 1.8" "1700 900 800 2" "900 1150 140 1.8" "1700 1100 300 2" "900 1150 140 1.8" "1500 1350 60 2")
totop() { local i; for i in 1 2 3 4 5 6 7 8; do adb shell input swipe 120 800 120 1800 80; sleep 0.7; done; sleep 1; onfeed || { echo "NICHT OBEN AUF DER STARTSEITE - Abbruch"; return 1; }; adb shell input swipe 120 1800 120 700 100; sleep 2.5; }
# endcheck NAME: Lade-Kreisel / Listenende in der Aufnahme? (grosse Bewegung blockiert: nur Hinweis über Wege)
# Reihen für YouTube 21.46: A = Hochkommen (vor jedem Test: zeigen + wegfahren), B = Wegfahren (vor jedem Test: zeigen)
S46A=("900 1300 90 2" "1700 1150 180 2" "900 1100 45 2.2" "900 1300 90 2" "1700 1150 180 2" "900 1500 200 2.2" "900 1300 90 2" "1700 1150 180 2" "700 1700 500 2.5" "900 1300 90 2" "1700 1150 180 2" "600 1800 1200 2.5")
S46AN=("zeigen" "weg" "U4.4kurz" "zeigen" "weg" "U3.0" "zeigen" "weg" "U2.0lang" "zeigen" "weg" "U1.0lang")
S46B=("900 1300 90 2" "1700 1100 200 2.2" "900 1300 90 2" "1700 1100 300 2.2" "900 1300 90 2" "1700 1100 430 2.2" "900 1300 90 2" "1700 900 800 2.2" "900 1300 90 2" "1500 1350 60 2.2")
S46BN=("zeigen" "D3.0" "zeigen" "D2.0" "zeigen" "D1.4" "zeigen" "D1.0" "zeigen" "Dflick")
# s46 NAME A|B [WHO]
s46() { local n=$1 p=$2 w=${3:-real}; ytfront || return 1; totop || return 1; [ $p = B ] && { adb shell input swipe 120 1800 120 700 100; sleep 2.5; }
  adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; if [ $p = A ]; then ser $n 50 "${S46A[@]}"; else ser $n 45 "${S46B[@]}"; fi; adb shell 'setprop log.tag.FShortsTrace INFO'
  [ "$w" != real ] && { WHO=$w java jt/Trk.java rec/$n.mp4 rec/$n.trk; WHO=real NOMOT=1 java jt/Trk.java rec/$n.mp4 rec/$n.real; }; true; }
# s46sum NAME A|B [REST]: pro Wischer Ereignis
s46sum() { local n=$1 nm i=0 s; [ $2 = A ] && nm=("${S46AN[@]}") || nm=("${S46BN[@]}"); mseg $n | awk '{printf "%s ", $4}'; echo
  for s in $(segstarts $n); do printf "%-9s %s\n" "${nm[$i]}" "$(ev $n $s ${3:-2274})"; i=$((i+1)); done; }
S46A=("900 1300 90 2" "1700 1150 180 2" "900 1100 45 2.2" "1700 1150 180 1.6" "900 1300 90 2" "1700 1150 180 2" "900 1500 200 2.2" "1700 1150 180 1.6" "900 1300 90 2" "1700 1150 180 2" "700 1700 500 2.5" "1700 1150 180 1.6" "900 1300 90 2" "1700 1150 180 2" "600 1800 1200 2.5")
S46AN=("zeigen" "weg" "U4.4kurz" "ausgl" "zeigen" "weg" "U3.0" "ausgl" "zeigen" "weg" "U2.0lang" "ausgl" "zeigen" "weg" "U1.0lang")
S46B=("900 1300 90 2" "1700 1100 200 2.2" "1700 1150 180 1.6" "900 1300 90 2" "1700 1100 300 2.2" "1700 1150 180 1.6" "900 1300 90 2" "1700 1100 430 2.2" "1700 1150 180 1.6" "900 1300 90 2" "1700 900 800 2.2" "1700 1150 180 1.6" "900 1300 90 2" "1500 1350 60 2.2")
S46BN=("zeigen" "D3.0" "ausgl" "zeigen" "D2.0" "ausgl" "zeigen" "D1.4" "ausgl" "zeigen" "D1.0" "ausgl" "zeigen" "Dflick")
s46() { local n=$1 p=$2 w=${3:-real}; ytfront || return 1; totop || return 1; adb shell input swipe 120 1800 120 700 100; sleep 2.5
  adb shell 'setprop log.tag.FShortsTrace VERBOSE'; live $n; if [ $p = A ]; then ser $n 70 "${S46A[@]}"; else ser $n 65 "${S46B[@]}"; fi; adb shell 'setprop log.tag.FShortsTrace INFO'
  [ "$w" != real ] && { WHO=$w java jt/Trk.java rec/$n.mp4 rec/$n.trk; WHO=real NOMOT=1 java jt/Trk.java rec/$n.mp4 rec/$n.real; }; true; }
# s46cmp GHOST OURS A|B: nebeneinander
s46cmp() { local g=($(segstarts $1)) o=($(segstarts $2)) nm i; [ $3 = A ] && nm=("${S46AN[@]}") || nm=("${S46BN[@]}")
  echo "Wege echt:   $(mseg $1 | awk '{printf "%s ", $4}')"; echo "Wege unsere: $(mseg $2 | awk '{printf "%s ", $4}')"
  for ((i=0;i<${#nm[@]};i++)); do printf "%-9s echt: %-30s | unsere: %s\n" "${nm[$i]}" "$(ev $1 ${g[$i]:-0} 2274)" "$(ev $2 ${o[$i]:-0} 2248)"; done; echo "$2: $(leak $2)"; }
# shadeser NAME: Benachrichtigungen auf/zu (hochwischen), Schnelleinstellungen ganz auf/zu (hochwischen), auf/zu (Zurück)
shadeser() { local n=$1; ytfront || return 1; adb shell setprop log.tag.FShortsTrace VERBOSE; live $n; recstart 20; sleep 0.5
  adb shell input swipe 540 5 540 1400 250; sleep 1.5; adb shell input swipe 540 2300 540 300 200; sleep 2
  adb shell input swipe 540 5 540 1400 250; sleep 1; adb shell input swipe 540 300 540 1800 250; sleep 1.5; adb shell input swipe 540 2300 540 300 200; sleep 2
  adb shell input swipe 540 5 540 2000 300; sleep 1.5; adb shell input keyevent KEYCODE_BACK; sleep 2.5
  recpull $n >/dev/null; adb shell setprop log.tag.FShortsTrace INFO; echo "$n: $(rbar $n | tail -1)"; }
# bstrip NAME A B [STEP]: untere 324 px, 4 Spalten
bstrip() { ffmpeg -loglevel error -y -i rec/$1.mp4 -vf "drawtext=text='%{n}':x=10:y=2110:fontsize=40:fontcolor=yellow:box=1:boxcolor=black@0.6:fontfile=/Windows/Fonts/arial.ttf,select='between(n,$2,$3)*not(mod(n-$2,${4:-1}))',crop=1080:324:0:2100,scale=360:-1,tile=4x$(( ( ($3-$2)/${4:-1} + 4 ) / 4 ))" -fps_mode passthrough -frames:v 1 rec/$1_b.png; echo rec/$1_b.png; }
shadeser() { local n=$1; ytfront || return 1; adb shell setprop log.tag.FShortsTrace VERBOSE; live $n; recstart 24; sleep 0.5
  adb shell input swipe 540 5 540 1400 250; sleep 1.5; adb shell input swipe 540 2390 540 600 200; sleep 2.2
  adb shell input swipe 540 5 540 1400 250; sleep 1; adb shell input swipe 540 300 540 1800 250; sleep 1.5; adb shell input swipe 540 2390 540 600 200; sleep 2.2
  adb shell input swipe 540 5 540 2000 300; sleep 1.5; adb shell input keyevent KEYCODE_BACK; sleep 2.2
  adb shell input swipe 540 5 540 1400 150; sleep 0.6; adb shell input keyevent KEYCODE_BACK; sleep 2.5
  recpull $n >/dev/null; adb shell setprop log.tag.FShortsTrace INFO; echo "$n: $(rbar $n | tail -1)"; }
# leave NAME: YouTube verlassen (Home-Geste, Home-Taste, Zurück, App-Wechsel-Geste) und zurück; Aufnahme
leave() { local n=$1; ytfront || return 1; live $n; recstart 30; sleep 0.5
  adb shell input swipe 540 2410 540 1200 150; sleep 2; front; adb shell monkey -p com.google.android.youtube -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 3
  adb shell input keyevent KEYCODE_HOME; sleep 2; front; adb shell monkey -p com.google.android.youtube -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 3
  adb shell input swipe 540 2410 540 1500 400; sleep 2; front; adb shell input keyevent KEYCODE_BACK; sleep 2.5
  adb shell input swipe 200 2405 900 2405 250; sleep 2; front; adb shell input swipe 900 2405 200 2405 250; sleep 3
  recpull $n >/dev/null; echo "$n: $(rbar $n | tail -1)"; }
ytstart() { adb shell am start -n com.google.android.youtube/com.google.android.apps.youtube.app.watchwhile.WatchWhileActivity >/dev/null 2>&1; }
leave() { local n=$1; ytfront || return 1; live $n; recstart 32; sleep 0.5
  adb shell input swipe 540 2410 540 1200 150; sleep 2; front; ytstart; sleep 3
  adb shell input keyevent KEYCODE_HOME; sleep 2; front; ytstart; sleep 3
  adb shell "input swipe 120 1700 120 900 100; input swipe 540 2410 540 1200 150"; sleep 2; front; ytstart; sleep 3
  adb shell "input swipe 120 900 120 1700 100; input swipe 540 2410 540 1200 150"; sleep 2; front; ytstart; sleep 3
  adb shell input swipe 200 2405 900 2405 250; sleep 2; front; adb shell input swipe 900 2405 200 2405 250; sleep 3
  recpull $n >/dev/null; echo "$n: $(rbar $n | tail -1)"; }
# longchk NAME: 65 s gemischt scrollen, dann echte Leiste suchen (Plus-Form und Profilbild-Form)
longchk() { local n=$1; ytfront || return 1; live $n; recstart 70; sleep 0.5
  sw() { adb shell input swipe 300 $1 300 $2 $3; sleep $4; }
  sw 1700 900 150 4; sw 900 1500 150 4; sw 1300 1500 400 3; sw 1700 900 150 3; sw 1500 1250 400 4; sw 900 1700 300 4
  sw 1700 900 120 2; sw 900 1600 120 3; sw 1600 1200 1200 4; sw 1200 1600 1200 4; sw 1700 900 150 5; sw 900 1500 150 4; sw 1700 1100 300 3; sw 900 1400 200 5
  recpull $n >/dev/null; WHO=real NOMOT=1 java jt/Trk.java rec/$n.mp4 rec/$n.real; echo "$n: $(rbar $n | tail -1) | $(leak $n)"; }
