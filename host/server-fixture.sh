# Sourced by server tests. Each case gets a fresh world and its own artifact
# directory. The optional observer mod stays outside the distributed package.
source "$(dirname "${BASH_SOURCE[0]}")/fleet-package.sh"
server_fixture() {
    local name=$1 hosts=$2 mode=$3 config=${4:-} pattern
    stage_package "$mode"
    args=(run --marrow-runtime "${MARROW_RUNTIME:-0.3.25}" --hosts "$hosts" --schedule queue --max-concurrency 1
          --kind server --mod "$source_dir" --level-type default --level-seed 12345
          --timeout 480 --cmd-delay 1 --post-cmd-wait 4 --out-dir "${RESULTS:-$PWD/build/$name}"
          --expect-log 'Ranged Pumps 0.1.2 initialized'
          --expect-log "$mode_log" --forbid-log "$other_log")
    if [[ $mode == fault ]]; then
        args+=(--expect-log RANGED_PUMPS_SIM_DISPATCH --expect-log RANGED_PUMPS_SIM_FAILOVER
               --expect-log PUMP_FAULT_MISSING_ID --forbid-log PUMP_FAULT_REPEAT)
    else
        args+=(--forbid-log RANGED_PUMPS_SIM_FAILOVER)
        if [[ -n ${SIM_MODS:-} ]]; then args+=(--expect-log RANGED_PUMPS_SIM_DISPATCH); fi
    fi
    if [[ $name == ports ]]; then
        args+=(--restart-expect-log "$mode_log" --restart-forbid-log "$other_log" --restart-forbid-log RANGED_PUMPS_SIM_FAILOVER)
        if [[ -n ${SIM_MODS:-} ]]; then args+=(--restart-expect-log RANGED_PUMPS_SIM_DISPATCH); fi
    fi
    if [[ -n $config ]]; then
        args+=(--mod-config "$PWD/tests/$config.bcfg=ranged-pumps.bcfg")
    fi
    for pattern in 'ERROR]' 'TRAP_' 'CMD_EXEC_FAIL' 'PUMP_PEER_FAIL' 'Exception' 'quarantined' \
        'Unknown or incomplete command' 'Incorrect argument' 'Failed to' 'CHUNK_MIRROR_FULL'; do
        args+=(--forbid-log "$pattern")
        if [[ $name == ports ]]; then args+=(--restart-forbid-log "$pattern"); fi
    done
}

issue() { args+=(--server-cmd "$1"); }
check() {
    issue "execute $1 run say PUMP_$2"
    args+=(--expect-log "[Server] PUMP_$2")
}
wait_for_ticks() {
    local i
    for ((i=0; i<$1; i++)); do issue 'time query gametime'; done
}
