#!/bin/bash

searchPath=${1:-./}  # Use default if nothing is set

JSON='{ "include":[] }'
readarray -t MODS < <(find "$searchPath" -type f -name manifest.json -exec sh -c 'dirname {}' \;  | sed 's|^./||')
[ -z ${GITHUB_RUN_ID+x} ] && printf '%s\n' "${MODS[@]}"
for i in "${MODS[@]}"
do
    [[ "$i" =~ "object_detection" ]] && continue;         # build is not successfull
    [[ "$i" =~ "spotify_connect_player" ]] && continue;   # skip because playwright dependency isn't supported on armhf
    [[ "$i" =~ ^core ]] && continue;                      # Core modules need no seperate image: https://github.com/fhempy/fhempy/issues/392

    REQS=$(jq -cr 'select(.requirements != []).requirements' ./"$i"/manifest.json)
    [[ -z $REQS ]] &&  REQS="[]"
    ADD_PKGS=""
    ARMV7=true

    # lameenc (dependency of piper-tts) has neither an sdist nor an armv7 wheel on PyPI
    [[ "$i" =~ ^piper$ ]] && ARMV7=false


    if [[ "$i" =~ ^(eq3bt|gfprobt|ble_reset|blue_connect|object_detection)$ ]]; then 
        ADD_PKGS="cmake ninja-build"
    elif [[ "$i" =~ ^(seatconnect|skodaconnect|miio|xiaomi_gateway3|xiaomi_gateway3_device|pyit600|esphome|tuya|homekit)$ ]]; then 
        ADD_PKGS="rustc cargo"
    fi
    JSON=$(echo "$JSON" | jq -c --argjson REQUIREMENTS $REQS --arg PACKAGES "$ADD_PKGS" --arg M "$i" --argjson ARMV7 "$ARMV7" '.include += [{"module": $M, "name": ($M | gsub("/"; "-")), "requirements": $REQUIREMENTS, "PKGS" : $PACKAGES, "armv7": $ARMV7} ]')
done
[ -z ${GITHUB_RUN_ID+x} ] && echo "$JSON" || echo "matrix=$JSON" >> $GITHUB_OUTPUT

exit 0
