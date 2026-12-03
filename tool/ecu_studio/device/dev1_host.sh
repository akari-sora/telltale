#!/bin/zsh
# Host side of the DEV-1 phone journeys, run on the machine that hosts the
# simulator, from the tree the APK was built from. Set DEV1_ADB_HOST (the ssh
# host the phone is attached to), DEV1_SERIAL (its adb serial) and, unless
# `adb` is on that host's PATH, DEV1_ADB.
#
#   dev1_host.sh up <evidence-dir>   ssh -R tunnel to the adb host, adb reverse,
#                                    supervisor (dev_supervisor.py serve)
#   dev1_host.sh phase <name>        set the supervisor phase, stop the rig app, wake,
#                                    start the rig app from the launcher
#   dev1_host.sh wait <name> [secs]  wait for that phase's RESULT line
#   dev1_host.sh elm-up | elm-down   pinned Ircama on loopback 35000 (Wi-Fi rig)
#   dev1_host.sh down                stop supervisor and tunnel, remove reverses
#
# PIDs live in $RUN; every stop is a plain kill of a recorded PID.
set -u
HERE=${0:A:h}
RUN=${DEV1_RUN:-/private/tmp/telltale-dev1/run}
TOKEN=$RUN/token
ADB_HOST=${DEV1_ADB_HOST:-}
ADB=${DEV1_ADB:-adb}
SERIAL=${DEV1_SERIAL:-}
# The supervisor reads the same three from its environment.
export DEV1_ADB_HOST=$ADB_HOST DEV1_ADB=$ADB DEV1_SERIAL=$SERIAL
PORTS=(35100 35190 35000)
CHECKOUT=${DEV1_CHECKOUT:-$HOME/Projects/scratch/telltale-ecu-studio-aux/upstream/bisak_openport-j2534}
SUP=(python3 -B $HERE/dev_supervisor.py --token-file $TOKEN)

die() { print -u2 -- "dev1_host: $*"; exit 1; }
alive() { [[ -f $1 ]] && kill -0 "$(<$1)" 2>/dev/null; }

case ${1:-} in
  elm-up|elm-down) ;;
  *) [[ -n $ADB_HOST && -n $SERIAL ]] ||
       die "set DEV1_ADB_HOST (the ssh host the phone is attached to) and DEV1_SERIAL (its adb serial)" ;;
esac

case ${1:-} in
  up)
    [[ $# == 2 ]] || die "usage: up <evidence-dir>"
    EV=$2
    mkdir -p $EV $RUN
    [[ -s $TOKEN ]] || die "missing $TOKEN"
    if ! alive $RUN/tunnel.pid; then
      forwards=()
      for p in $PORTS; do forwards+=(-R 127.0.0.1:$p:127.0.0.1:$p); done
      nohup ssh -o BatchMode=yes -o ExitOnForwardFailure=yes -o ServerAliveInterval=15 \
        -N $forwards $ADB_HOST > $RUN/tunnel.log 2>&1 &
      print $! > $RUN/tunnel.pid
      sleep 3
      alive $RUN/tunnel.pid || die "tunnel did not stay up: $(<$RUN/tunnel.log)"
    fi
    $SUP device reverse-add $PORTS || die "adb reverse failed"
    if ! alive $RUN/supervisor.pid; then
      # DEV1_LAN_LISTEN=<this host's LAN address> DEV1_LAN_ALLOW=<phone's>:
      # also relay both ports over Wi-Fi (APK built with that address).
      lan=()
      [[ -n ${DEV1_LAN_LISTEN:-} ]] &&
        lan=(--lan-listen $DEV1_LAN_LISTEN --lan-allow ${=DEV1_LAN_ALLOW:-})
      nohup $SUP serve --checkout $CHECKOUT --evidence $EV --mode clean $lan \
        > $EV/serve.out 2>&1 &
      print $! > $RUN/supervisor.pid
      print $EV > $RUN/evidence.path
      for i in {1..60}; do grep -q '"serving"' $EV/serve.out 2>/dev/null && break; sleep 0.5; done
      grep -q '"serving"' $EV/serve.out || die "supervisor did not start: $(tail -5 $EV/serve.out)"
    fi
    $SUP client PING
    ;;
  phase)
    [[ $# == 2 ]] || die "usage: phase <name>"
    $SUP client PHASE $2
    # A finished test leaves its process alive; start the phase in a new one.
    $SUP device force-stop
    $SUP device wake
    $SUP device launch
    ;;
  wait)
    [[ $# -ge 2 ]] || die "usage: wait <name> [secs]"
    EV=$(<$RUN/evidence.path)
    secs=${3:-900}
    before=$(grep -c "\"phase\": \"$2\"" $EV/results.jsonl 2>/dev/null)
    for (( i = 0; i < secs; i += 2 )); do
      now=$(grep -c "\"phase\": \"$2\"" $EV/results.jsonl 2>/dev/null)
      if (( ${now:-0} > ${before:-0} )); then
        sleep 3  # let the reporter print its last line
        $SUP client SHOTS pull  # screenshots wait on the phone until now
        # The streamed logcat resumes after a USB reset with a gap; keep the
        # phone's own buffer as well.
        ssh -o BatchMode=yes -T $ADB_HOST "$ADB -s $SERIAL logcat -d -v threadtime" \
          > $EV/logcat-buffer-$2-$(date +%H%M%S).txt 2>/dev/null
        grep "\"phase\": \"$2\"" $EV/results.jsonl | tail -1
        exit 0
      fi
      sleep 2
    done
    die "no RESULT for $2 within ${secs}s"
    ;;
  elm-up)
    # Pinned Ircama ELM327-emulator 3.0.5 on loopback 35000 for the Wi-Fi rig.
    venv=${DEV1_ELM_VENV:-/private/tmp/telltale-dev1/elm-venv}
    rm -rf $RUN/elm && mkdir -m 700 $RUN/elm
    nohup $venv/bin/python ${HERE:h:h}/ble_test_rig/emulator_entrypoint.py \
      --pid-directory $RUN/elm -n 35000 -s car -d -b $RUN/elm/batch.log \
      > $RUN/elm/elm.log 2>&1 &
    print $! > $RUN/elm.pid
    for i in {1..60}; do nc -z 127.0.0.1 35000 2>/dev/null && break; sleep 0.5; done
    nc -z 127.0.0.1 35000 || die "Ircama did not listen on 35000"
    ;;
  elm-down)
    [[ -f $RUN/elm/ircama.pid ]] && kill "$(<$RUN/elm/ircama.pid)" 2>/dev/null
    alive $RUN/elm.pid && kill "$(<$RUN/elm.pid)"
    rm -f $RUN/elm.pid
    ;;
  down)
    if alive $RUN/supervisor.pid; then kill "$(<$RUN/supervisor.pid)"; sleep 3; fi
    rm -f $RUN/supervisor.pid
    $SUP device reverse-remove $PORTS
    if alive $RUN/tunnel.pid; then kill "$(<$RUN/tunnel.pid)"; fi
    rm -f $RUN/tunnel.pid
    ;;
  *) sed -n '2,14p' $0; exit 2 ;;
esac
