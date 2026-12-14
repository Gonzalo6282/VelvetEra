#!/bin/zsh
# App Store screenshots for Velvet Era: builds the demo app (VE_TEST_FLAGS=VETEST), then shoots every
# screen on the biggest iPhone (6.9") and the 13" iPad simulators.
# Usage (from the repo root): zsh VelvetEra/Tools/screenshots/shoot.sh <out dir> [spm dir]
# SHOTS="widgets today" limits the run to those screens.
# Writes <out>/{iphone,ipad}-raw/<screen>.png and <out>/log.txt.
OUT=${1:?out dir}; SPM=${2:-.spm}
mkdir -p $OUT; LOG=$OUT/log.txt; echo "started $(date)" > $LOG
HERE=${0:A:h}
SCREENS=(${=SHOTS:-today audit era plan board closet capsule eracard widgets welcome result skin me paywall})
BUNDLE=com.sliceoflife.velvetera

# Photos (Unsplash) into $OUT/photos.
mkdir -p $OUT/photos
grep -v '^#' $HERE/photos.txt | while read KEY ID PAGE; do
  [[ -z $KEY ]] && continue
  curl -sfL "https://images.unsplash.com/$ID?w=900&q=80&fm=jpg&fit=max" -o $OUT/photos/$KEY.jpg || echo "photo failed $KEY" >> $LOG
done
echo "photos: $(ls $OUT/photos | wc -l)" >> $LOG

xcodebuild build -project VelvetEra/VelvetEra.xcodeproj -scheme VelvetEra -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/shots -clonedSourcePackagesDirPath $SPM \
  CODE_SIGNING_ALLOWED=NO VE_TEST_FLAGS=VETEST > $OUT/build.log 2>&1
echo "build exit $?" >> $LOG; grep "error:" $OUT/build.log | sort -u >> $LOG
APP=build/shots/Build/Products/Debug-iphonesimulator/VelvetEra.app
[[ -d $APP ]] || { echo "no app" >> $LOG; exit 1; }

# Newest iOS runtime, newest Pro Max iPhone and 13-inch iPad Pro.
pick() { python3 -c "
import json,re,subprocess,sys
d=json.loads(subprocess.check_output(['xcrun','simctl','list','-j']))
if sys.argv[1]=='runtime':
  r=[x for x in d['runtimes'] if x.get('platform')=='iOS' and x['isAvailable']]
  r.sort(key=lambda x:[int(p) for p in x['version'].split('.')]); print(r[-1]['identifier'])
else:
  t=[x for x in d['devicetypes'] if re.fullmatch(sys.argv[1], x['name'])]
  t.sort(key=lambda x:[int(n) for n in re.findall(r'\d+', x['name'])] or [0]); print(t[-1]['identifier'], t[-1]['name'])
" "$1"; }
RUNTIME=$(pick runtime)
read PHONE_T PHONE_N <<< "$(pick 'iPhone \d+ Pro Max')"
read IPAD_T IPAD_N <<< "$(pick 'iPad Pro 13-inch.*')"
echo "runtime $RUNTIME | $PHONE_N | $IPAD_N" >> $LOG

shoot() {  # kind devicetype
  local KIND=$1 TYPE=$2
  local SIM=$(xcrun simctl create "shots-$KIND" $TYPE $RUNTIME)
  xcrun simctl boot $SIM; xcrun simctl bootstatus $SIM -b > /dev/null
  xcrun simctl ui $SIM content_size large
  xcrun simctl status_bar $SIM override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  mkdir -p $OUT/$KIND-raw
  for S in $SCREENS; do
    xcrun simctl uninstall $SIM $BUNDLE 2>/dev/null; xcrun simctl install $SIM $APP
    local DATA=$(xcrun simctl get_app_container $SIM $BUNDLE data)
    mkdir -p "$DATA/Documents/demo-photos"; cp $OUT/photos/*.jpg "$DATA/Documents/demo-photos/" 2>/dev/null
    local EXTRA=(-premium); [[ $S == paywall ]] && EXTRA=()
    xcrun simctl launch $SIM $BUNDLE -veDemo $S $EXTRA -AppleLanguages "(en)" -AppleLocale en_US >> $LOG 2>&1
    sleep 18
    xcrun simctl io $SIM screenshot $OUT/$KIND-raw/$S.png >> $LOG 2>&1
    xcrun simctl terminate $SIM $BUNDLE
    echo "shot $KIND $S" >> $LOG
  done
  xcrun simctl shutdown $SIM
}
shoot iphone $PHONE_T
shoot ipad $IPAD_T
echo "finished $(date)" >> $LOG
