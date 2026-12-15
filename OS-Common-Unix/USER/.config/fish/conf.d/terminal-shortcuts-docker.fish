#!/usr/bin/env fish

# 🅲 🅷 🅰 🅽 🅳 🅴 🆁
# ---------------------------------------------------------------------
# FISH shell shortcuts for docker commands

# ======================================================================
# NOTE: All commands below need root access (sudo)
#       To avoid that, add current user to Docker group
#       Ref: https://docs.docker.com/engine/install/linux-postinstall/
# ======================================================================

# Don't load this script for non-interactive shells
status is-interactive; or return 0

# QEMU is a type-2 hypervisor that allows you to run virtual machines on your host system.
# It can emulate a wide range of architectures, including x86 and ARM.
# The qemu-system-aarch64 package provides an AArch64 (ARM64) system emulator,
# which can be used to emulate an entire system, including the CPU and various peripheral devices.
# To build code on Raspberry Pi, QEMU can be used to simulate an AArch64 system on an x86 machine
abbr dqemu  'docker run --privileged --rm tonistiigi/binfmt --install all'
abbr dclean 'docker system prune --force'
abbr dpurge 'docker system prune --all --volumes --force'
abbr drm    'docker image rm --force' # Remove a specific image -> Pass image id as param
# Tab-completion for the 'drm' abbr/command
complete -c drm -f -a "(docker images --format '{{.Repository}}:{{.Tag}}\t{{.Size}} ({{.ID}})' 2>/dev/null | string replace -r '^<none>:<none>\t' '' | string match -v '<none>*')"

# List all images and containers
function dl --description "Color-coded table overview of Docker containers, networks, and images"
    if not command -q docker; or not docker info >/dev/null 2>&1
        set_color -o brred; echo "Docker daemon is not running."; set_color normal
        return 1
    end

    set -l rule (string repeat -n 78 '─')
    set -l c_reset (set_color normal)
    set -l c_dim (set_color brblack)

    # Strict entity color coding
    set -l c_cont (set_color -o brcyan)
    set -l c_img (set_color -o bryellow)
    set -l c_net (set_color -o brmagenta)

    # Status colors (green reserved exclusively for running status)
    set -l c_run (set_color brgreen)
    set -l c_stop (set_color brred)

    # ── 1. CONTAINERS ───────────────────────────────────────────────────────
    printf '\n%sCONTAINERS%s\n%s\n' $c_cont $c_reset $rule

    set -l c_ids (docker ps -aq)
    if test -z "$c_ids"
        printf "%sNo containers found.%s\n" $c_dim $c_reset
    else
        # Map container ID -> human-readable status duration from docker ps (e.g. "Up 2 hours", "Exited (0) 3 days ago")
        set -l ps_ids
        set -l ps_durations
        for ps_line in (docker ps -a --format '{{.ID}}|{{.Status}}')
            set -l pf (string split '|' -- $ps_line)
            set -a ps_ids $pf[1]
            set -l dur (string replace -r '^Up ' '' -- "$pf[2]")
            set -a ps_durations $dur
        end

        set -l c_rows "NAME\tSTATUS\tSINCE / DURATION\tIMAGE\tNETWORK & IP"

        for line in (docker inspect --format '{{slice .Id 0 12}}|{{slice .Name 1}}|{{.State.Status}}|{{.Config.Image}}|{{range $net, $conf := .NetworkSettings.Networks}}{{$net}}={{if $conf.IPAddress}}{{$conf.IPAddress}}{{else}}none{{end}};{{end}}' $c_ids)
            set -l f (string split '|' -- $line)
            set -l cid $f[1]
            set -l cname "$c_cont$f[2]$c_reset"
            set -l raw_stat $f[3]
            set -l cimg "$c_img$f[4]$c_reset"
            set -l raw_nets (string split -n ';' -- "$f[5]")

            # Look up duration
            set -l cdur "-"
            for idx in (seq (count $ps_ids))
                if test "$ps_ids[$idx]" = "$cid"
                    set cdur $ps_durations[$idx]
                    break
                end
            end

            set -l cstat ""
            if test "$raw_stat" = "running"
                set cstat "$c_run$raw_stat$c_reset"
            else
                set cstat "$c_stop$raw_stat$c_reset"
                set cdur "$c_dim$cdur$c_reset"
            end

            # Format networks in magenta + IP in dim text
            set -l cnets ""
            if test (count $raw_nets) -eq 0
                set cnets "$c_dim-$c_reset"
            else
                set -l net_parts
                for item in $raw_nets
                    set -l kv (string split '=' -- $item)
                    if test "$kv[2]" = "none"
                        set -a net_parts "$c_net$kv[1]$c_reset"
                    else
                        set -a net_parts "$c_net$kv[1]$c_reset $c_dim($kv[2])$c_reset"
                    end
                end
                set cnets (string join ", " $net_parts)
            end

            set c_rows "$c_rows\n$cname\t$cstat\t$cdur\t$cimg\t$cnets"
        end
        printf "%b\n" "$c_rows" | column -t -s \t -o "   "
    end

    # ── 2. NETWORKS ─────────────────────────────────────────────────────────
    printf '\n%sNETWORKS%s\n%s\n' $c_net $c_reset $rule

    set -l n_ids (docker network ls -q)
    set -l n_rows "NETWORK\tDRIVER\tSUBNET\tCONNECTED CONTAINERS"

    for line in (docker network inspect --format '{{.Name}}|{{.Driver}}|{{range .IPAM.Config}}{{.Subnet}}{{end}}|{{range $id, $c := .Containers}}{{$c.Name}}={{index (split $c.IPv4Address "/") 0}};{{end}}' $n_ids)
        set -l f (string split '|' -- $line)
        set -l nname "$c_net$f[1]$c_reset"
        set -l ndrv $f[2]
        set -l nsub $f[3]
        test -z "$nsub"; and set nsub "$c_dim-$c_reset"
        set -l raw_conts (string split -n ';' -- "$f[4]")

        set -l ncont ""
        if test (count $raw_conts) -eq 0
            set ncont "$c_dim(none)$c_reset"
        else
            set -l cont_parts
            for item in $raw_conts
                set -l kv (string split '=' -- $item)
                set -a cont_parts "$c_cont$kv[1]$c_reset $c_dim($kv[2])$c_reset"
            end
            set ncont (string join ", " $cont_parts)
        end

        set n_rows "$n_rows\n$nname\t$ndrv\t$nsub\t$ncont"
    end
    printf "%b\n" "$n_rows" | column -t -s \t -o "   "

    # ── 3. IMAGES ───────────────────────────────────────────────────────────
    printf '\n%sIMAGES%s\n%s\n' $c_img $c_reset $rule

    set -l img_lines (docker images --format '{{.Repository}}:{{.Tag}}|{{.ID}}|{{.Size}}|{{.CreatedSince}}')
    if test -z "$img_lines"
        printf "%sNo images found.%s\n" $c_dim $c_reset
    else
        set -l used_img_ids
        set -l used_img_names
        if test -n "$c_ids"
            for cline in (docker inspect --format '{{slice .Image 7 19}}|{{slice .Name 1}}' $c_ids)
                set -l cf (string split '|' -- $cline)
                set -a used_img_ids $cf[1]
                set -a used_img_names $cf[2]
            end
        end

        set -l i_rows "REPOSITORY:TAG\tID\tSIZE\tCREATED\tUSED BY"
        for line in $img_lines
            set -l f (string split '|' -- $line)
            set -l repo "$c_img$f[1]$c_reset"
            set -l iid $f[2]
            set -l isize $f[3]
            set -l icreated $f[4]

            set -l consumers
            for idx in (seq (count $used_img_ids))
                if test "$used_img_ids[$idx]" = "$iid"
                    set -a consumers "$c_cont$used_img_names[$idx]$c_reset"
                end
            end

            set -l used_str ""
            if test (count $consumers) -gt 0
                set used_str (string join ', ' $consumers)
            else
                set used_str "$c_dim(unused)$c_reset"
            end

            set i_rows "$i_rows\n$repo\t$iid\t$isize\t$icreated\t$used_str"
        end
        printf "%b\n" "$i_rows" | column -t -s \t -o "   "
    end
    echo
end

# List all docker shortcuts
function dhelp
    printf '\n🐳 DOCKER shorcut commands\n'
    printf '-------------------------------------------------------------\n'
    printf 'dl     --> Lists all images and containers \n'
    printf 'drm    --> Removes a specific image - Pass image id as param \n'
    printf 'dclean --> Removes dangling images, stopped containers and unused networks \n'
    printf 'dpurge --> All of "dclean" + unused images and anonymous volumes \n'
    printf 'dqemu  --> QEMU Emulator mode \n'
end
