function ports --description "List listening TCP sockets"
    require_command lsof; or return

    printf '%-18s %-6s %-6s %-6s %-16s %s\n' ADDRESS FAMILY PROTO PID COMMAND USER
    command lsof -nP -iTCP -sTCP:LISTEN | awk '
        NR > 1 {
            port = $9
            sub(/^.*:/, "", port)
            printf "%s\t%-18s %-6s %-6s %-6s %-16s %s\n", port, $9, $5, $8, $2, $1, $3
        }
    ' | sort -n | cut -f2-
    set -l rc $pipestatus[1]
    test $rc -eq 1; and return 0
    return $rc
end
