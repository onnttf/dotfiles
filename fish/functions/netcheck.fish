function netcheck --description "Check HTTPS reachability"
    if contains -- "$argv[1]" -h --help
        echo "Usage: netcheck [url]"
        return 0
    end
    if test (count $argv) -gt 1
        echo "Usage: netcheck [url]" >&2
        return 2
    end

    require_command curl; or return

    set -l google https://www.google.com/generate_204
    set -l domestic https://www.baidu.com/ \
        https://www.taobao.com/ \
        https://www.jd.com/ \
        https://www.bilibili.com/ \
        https://www.sina.com.cn/
    set -l overseas $google \
        https://www.youtube.com/ \
        https://github.com/ \
        https://www.wikipedia.org/ \
        https://www.cloudflare.com/
    set -l urls $domestic $overseas
    if set -q argv[1]
        set urls "$argv[1]"
    end

    set -l exit_domestic '-'
    set -l exit_overseas '-'
    if not set -q argv[1]
        for entry in domestic=https://4.wsmdn.top/ overseas=https://api.ipify.org/
            set -l kind (string sub -l 8 -- $entry)
            set -l url (string replace -r '^[a-z]+=' '' -- "$entry")
            set -l address (command curl --disable --silent --fail --ipv4 \
                --proto '=https' --connect-timeout 3 --max-time 5 --max-filesize 128 -- "$url")
            if test $status -eq 0; and string match -qr '^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$' -- "$address"
                set address (string trim -- "$address")
                if test "$kind" = domestic
                    set exit_domestic $address
                else
                    set exit_overseas $address
                end
            end
        end
    end

    printf '%-12s %-15s %-8s %-8s %-7s %s\n' LOCAL 'EXIT IP' REGION CODE TIME TARGET

    set -l passed 0
    for url in $urls
        set -l region Custom
        if contains -- "$url" $domestic
            set region China
        else if contains -- "$url" $overseas
            set region Overseas
        end

        set -l exit_ip $exit_overseas
        if test "$region" = China
            set exit_ip $exit_domestic
        else if test "$region" = Custom
            set exit_ip '-'
        end

        set -l result (command curl --disable --silent --globoff \
            --proto '=https,http' --connect-timeout 3 --max-time 5 \
            --output /dev/null \
            --write-out '%{http_code} %{time_total} %{local_ip}' -- "$url")
        set -l curl_status $status
        set -l fields (string split ' ' -- "$result")

        set -l local_ip '-'
        if test -n "$fields[3]"
            set local_ip $fields[3]
        end

        if test $curl_status -ne 0
            printf '%-12s %-15s %-8s %-8s %-7s %s\n' \
                $local_ip $exit_ip $region curl:$curl_status - "$url"
        else if string match -qr '^[23][0-9]{2}$' -- "$fields[1]"
            printf '%-12s %-15s %-8s %-8s %-7s %s\n' \
                $local_ip $exit_ip $region "$fields[1]" (printf '%.2f s' "$fields[2]") "$url"
            set passed (math "$passed + 1")
        else
            printf '%-12s %-15s %-8s %-8s %-7s %s\n' \
                $local_ip $exit_ip $region "$fields[1]" (printf '%.2f s' "$fields[2]") "$url"
        end
    end

    printf '%s/%s passed\n' $passed (count $urls)

    test $passed -eq (count $urls)
end
