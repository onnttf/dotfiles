function ip --description "Show IPv4 addresses by interface"
    require_command ifconfig; or return
    require_command awk; or return

    printf '%-12s %s\n' INTERFACE ADDRESS
    command ifconfig | awk '
        /^[a-z0-9]+:/ { iface = $1; sub(/:$/, "", iface); next }
        /^[ \t]+inet / { printf "%-12s %s\n", iface, $2 }
    '
end
