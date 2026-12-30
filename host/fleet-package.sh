# Stage only explicitly requested fixtures. Leave the distributed source and
# provider checkout unchanged. SIM_MODS names the directory containing the
# optional provider (and its library for split distributions).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
stage_package() {
    local fixture=$1
    source_dir="$PWD/ranged_pumps"
    mode_log=RANGED_PUMPS_MODE_STANDALONE
    other_log=RANGED_PUMPS_MODE_SIM_HOST
    if [[ $fixture != solo || -n ${SIM_MODS:-} ]]; then
        stage=$(mktemp -d)
        trap 'rm -rf -- "$stage"' EXIT
        source_dir="$stage/combo"
        mkdir "$source_dir"
        cp -R ranged_pumps "$source_dir/ranged_pumps"
        if [[ $fixture == peer ]]; then cp -R tests/peer "$source_dir/pump_peer"; fi
        if [[ $fixture == fault ]]; then
            cp -R tests/fault "$source_dir/pump_fault"
            mode_log=RANGED_PUMPS_MODE_SIM_HOST
            other_log=RANGED_PUMPS_MODE_STANDALONE
        elif [[ -n ${SIM_MODS:-} ]]; then
            if [[ -f $SIM_MODS/marrow.blood ]]; then
                cp -R "$SIM_MODS" "$source_dir/pulse"
            elif [[ -d $SIM_MODS/pulse ]]; then
                cp -R "$SIM_MODS/pulse" "$source_dir/"
            else
                cp -R "$SIM_MODS/marrow_sim_host" "$source_dir/"
                if [[ -d $SIM_MODS/marrow_sim_sched ]]; then cp -R "$SIM_MODS/marrow_sim_sched" "$source_dir/"; fi
            fi
            mode_log=RANGED_PUMPS_MODE_SIM_HOST
            other_log=RANGED_PUMPS_MODE_STANDALONE
        fi
        marrow check ranged_pumps --strict-wiring --sandbox --check-textures
        marrow check "$source_dir" --strict-wiring --check-textures
    fi
}
