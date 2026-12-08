if command -q docker
    bind \ed fdocker_containers
end

function fdocker_containers --description 'Browse Docker containers with colored preview and lifecycle actions'
    set -l ids (docker ps -aq)
    if test -z "$ids"
        echo "No Docker containers found."
        commandline -f repaint
        return 1
    end

    set -l c_reset (set_color normal)
    set -l c_green (set_color -o green)
    set -l c_yellow (set_color yellow)

    set -l raw_rows "NAME\tID\tSTATUS"
    for line in (docker inspect --format '{{slice .Name 1}}|{{slice .Id 0 12}}|{{.State.Status}}' $ids)
        set -l f (string split '|' -- $line)
        set -l st "$f[3]"
        if test "$st" = "running"
            set st "$c_green$st$c_reset"
        else
            set st "$c_yellow$st$c_reset"
        end
        set raw_rows "$raw_rows\n$f[1]\t$f[2]\t$st"
    end

    set -l preview_cmd 'printf "%b" "$(docker inspect --format \'
\033[1;36m━━ IMAGE ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m
  \033[0;36m{{.Config.Image}}\033[0m

\033[1;35m━━ NETWORKS & IPs ━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m
{{range $net, $conf := .NetworkSettings.Networks}}  \033[0;35m{{$net}}: {{if $conf.IPAddress}}{{$conf.IPAddress}}{{else}}none{{end}}\033[0m
{{else}}  \033[0;35mnone\033[0m
{{end}}
\033[1;34m━━ PORTS ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m
{{range $p, $conf := .NetworkSettings.Ports}}  \033[0;34m{{$p}} {{if $conf}}-> {{(index $conf 0).HostIp}}:{{(index $conf 0).HostPort}}{{else}}(unmapped){{end}}\033[0m
{{else}}  \033[0;34mnone\033[0m
{{end}}\' {2})"'

    set -l toggle_cmd 'sh -c \'
        if [ "$(docker inspect --format "{{.State.Running}}" "$1" 2>/dev/null)" = "true" ]; then
            docker stop "$1" >/dev/null 2>&1
        else
            docker start "$1" >/dev/null 2>&1
        fi
    \' _ {2}'

    set -l reload_cmd 'fish -c \'
        set c_reset (set_color normal); set c_green (set_color -o green); set c_yellow (set_color yellow)
        set raw "NAME\tID\tSTATUS"
        set ids (docker ps -aq); test -z "$ids"; and exit 0
        for line in (docker inspect --format "{{slice .Name 1}}|{{slice .Id 0 12}}|{{.State.Status}}" $ids)
            set f (string split "|" -- $line)
            set st "$f[3]"
            test "$st" = "running"; and set st "$c_green$st$c_reset"; or set st "$c_yellow$st$c_reset"
            set raw "$raw\n$f[1]\t$f[2]\t$st"
        end
        printf "%b\n" "$raw" | column -t -s \t -o "    "
    \''

    set -l fzf_opts (string split -n ' ' -- $fzf_window_options)

    set -l selection (
        printf "%b\n" "$raw_rows" | column -t -s \t -o "    " |
        fzf $fzf_opts \
            --ansi --exact --header-lines=1 \
            --preview "$preview_cmd" \
            --bind "ctrl-s:execute-silent($toggle_cmd)+reload($reload_cmd)+refresh-preview" \
            --bind "ctrl-r:execute-silent(docker restart {2} >/dev/null 2>&1)+reload($reload_cmd)+refresh-preview" \
            --bind 'enter:accept' \
            --expect='ctrl-n,ctrl-i' \
            --footer='Insert: Enter ID │ Ctrl-N Name │ Ctrl-I IP'\n'Action: Ctrl-S Start/Stop │ Ctrl-R Restart' \
            --prompt='Containers ➤ '
    )

    if test (count $selection) -ge 1; and test -n "$selection[-1]"
        set -l key ""
        test (count $selection) -ge 2; and set key $selection[1]

        set -l clean_line (string replace -ra '\e\[[0-9;]*[a-zA-Z]|\r' '' -- $selection[-1])
        set -l parts (string split -n ' ' -- $clean_line)
        set -l picked_name $parts[1]
        set -l picked_id $parts[2]

        set -l insert_text ""
        switch "$key"
            case ctrl-n
                set insert_text "$picked_name"
            case ctrl-i
                set insert_text (docker inspect --format '{{range .NetworkSettings.Networks}}{{if .IPAddress}}{{.IPAddress}} {{end}}{{end}}' "$picked_id" | string trim)
            case '*'
                set insert_text "$picked_id"
        end

        commandline -i -- "$insert_text"
    end

    commandline -f repaint
end
