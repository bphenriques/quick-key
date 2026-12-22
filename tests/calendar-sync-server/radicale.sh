# A throwaway radicale on 127.0.0.1:$PORT with one user, its storage in the folder given; foreground.
work=$1
mkdir -p "$work"
printf '%s:%s\n' "$USERNAME" "$PASSWORD" > "$work/users"
cat > "$work/radicale.conf" <<CONF
[server]
hosts = 127.0.0.1:$PORT
[auth]
type = htpasswd
htpasswd_filename = $work/users
htpasswd_encryption = plain
[rights]
type = owner_only
[storage]
filesystem_folder = $work/storage
[logging]
level = warning
CONF
exec radicale --config "$work/radicale.conf"
