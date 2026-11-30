# Minis VPS file channel (fix3, private build) — login-shell setup.
# Runs via /etc/profile.d. Keeps the channel ready without any user setup:
# creates ~/inbox and fixes the injected key's permissions (the bundle
# overlay restores it as 0644 on every boot; ssh needs 0600).

if [ -n "${HOME:-}" ]; then
  mkdir -p "$HOME/inbox" 2>/dev/null
  if [ -f "$HOME/.ssh/minis_vps" ]; then
    chmod 600 "$HOME/.ssh/minis_vps" 2>/dev/null
    # One calm status line, interactive shells only — the agent's
    # non-interactive shells must stay silent.
    case $- in
      *i*) echo "📥 VPS 文件通道已连接 · lsvps 看文件 · getvps <文件名> 取文件" ;;
    esac
  fi
fi
