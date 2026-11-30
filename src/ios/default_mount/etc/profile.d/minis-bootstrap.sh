# fix4 merged edition — first-launch auto-install trigger.
# Interactive login shells only: the agent's non-interactive shells must
# never block on a multi-minute install. Once aojit-bootstrap succeeds
# it writes ~/.minis-bootstrap/done and this hook goes silent forever.

case $- in
  *i*)
    if [ -z "${HOME:-}" ]; then
      :
    elif [ ! -e "$HOME/.minis-bootstrap/done" ] && command -v aojit-bootstrap >/dev/null 2>&1; then
      echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
      echo "📦 上号就用版：首次启动，正在自动装好 AOJIT 全家桶 + gh"
      echo "   需要几分钟（视网络），装完自动验版；中断也没事，下次继续。"
      echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
      aojit-bootstrap || true
    fi
    ;;
esac
