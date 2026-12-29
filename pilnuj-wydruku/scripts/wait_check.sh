#!/bin/zsh
# usage: wait_check.sh <minutes>; polls printer state every 60 s (read-only), then runs one full print check
source ~/ha-secrets/ha-env.sh
PC=~/code/home-assistant/tools/print_check.sh   # HA's LAN address and the printer's entity prefix are read from here
IP=$(sed -nE 's/.*--resolve "\$H:8123:([0-9.]+)".*/\1/p' $PC | head -1); p=$(sed -nE 's/^p = "([^"]+)".*/\1/p' $PC | head -1)
[[ -n $IP && -n $p ]] || { echo "ERROR: could not read settings from $PC"; exit 1; }
H=${HA_URL#https://}; H=${H%%:*}
st() { curl -s -m 15 --resolve "$H:8123:$IP" -H "Authorization: Bearer $HA_TOKEN" "$HA_URL/api/states/$1" | python3 -c 'import json,sys
try: print(json.load(sys.stdin)["state"])
except Exception: print("noanswer")'; }
end=$(( $(date +%s) + $1*60 ))
while (( $(date +%s) < end )); do
  sleep 60
  s=$(st sensor.${p}status_druku); e=$(st binary_sensor.${p}blad_drukowania); h=$(st binary_sensor.${p}bledy_hms)
  if [[ ($s != running && $s != noanswer) || $e == on || $h == on ]]; then echo "EARLY WAKE: status=$s error=$e hms=$h"; break; fi
done
cd ~/code/home-assistant
tools/print_check.sh || { echo "first attempt failed, retrying in 60 s"; sleep 60; tools/print_check.sh || echo "SECOND FAILURE"; }
