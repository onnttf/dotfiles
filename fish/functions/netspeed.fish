function netspeed --description "Measure HTTP download throughput"
    if contains -- "$argv[1]" -h --help
        echo "Usage: netspeed [download-url]"
        return 0
    end
    if test (count $argv) -gt 1
        echo "Usage: netspeed [download-url]" >&2
        return 2
    end

    require_command curl; or return

    set -l url 'https://speed.cloudflare.com/__down?bytes=10000000'
    set -l rounds 10
    if set -q argv[1]
        set url "$argv[1]"
        set rounds 1
    end

    printf 'Download  %s\n' "$url"
    printf '%-12s %-6s %-8s %-12s %-10s %s\n' LOCAL ROUND CODE RATE SIZE TIME

    set -l passed 0
    set -l total_rate 0
    set -l peak_rate 0
    for round in (seq $rounds)
        set -l result (command curl --disable --silent --fail --globoff \
            --proto '=https,http' --proto-redir '=https,http' --location --max-redirs 5 \
            --connect-timeout 5 --max-time 20 --output /dev/null \
            --write-out '%{http_code} %{size_download} %{speed_download} %{time_total} %{local_ip}' -- "$url")
        set -l curl_status $status
        set -l fields (string split ' ' -- "$result")

        set -l local_ip '-'
        if test -n "$fields[5]"
            set local_ip $fields[5]
        end

        if test $curl_status -ne 0
            printf '%-12s %-6s %-8s %-12s %-10s %s\n' \
                $local_ip $round/$rounds curl:$curl_status - - -
            continue
        end

        set -l size (math "$fields[2] / 1000000")
        set -l time (printf '%.2f s' "$fields[4]")

        if not string match -qr '^2[0-9]{2}$' -- "$fields[1]"; or test "$fields[2]" -eq 0
            printf '%-12s %-6s %-8s %-12s %-10s %s\n' \
                $local_ip $round/$rounds "$fields[1]" - (printf '%.2f MB' $size) $time
            continue
        end

        set -l mbps (math "$fields[3] * 8 / 1000000")
        set total_rate (math "$total_rate + $mbps")
        set peak_rate (math "max($peak_rate, $mbps)")
        set passed (math "$passed + 1")

        printf '%-12s %-6s %-8s %-12s %-10s %s\n' \
            $local_ip $round/$rounds "$fields[1]" (printf '%.2f Mbps' $mbps) \
            (printf '%.2f MB' $size) $time
    end

    if test $passed -eq 0
        return 1
    end

    printf 'Average %.2f Mbps | Peak %.2f Mbps (%s/%s passed)\n' \
        (math "$total_rate / $passed") $peak_rate $passed $rounds
end
