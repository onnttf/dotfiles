function mysqlc --description "Open a MySQL shell with a password"
    if test (count $argv) -ne 5
        echo "Usage: mysqlc <host> <port> <user> <password> <database>" >&2
        return 2
    end

    require_command mysql; or return

    MYSQL_PWD="$argv[4]" command mysql \
        --host="$argv[1]" \
        --port="$argv[2]" \
        --user="$argv[3]" \
        --database="$argv[5]" \
        --default-character-set=utf8mb4
end
