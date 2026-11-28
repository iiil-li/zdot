# On chunkian, keep interactive coding harnesses in detachable tmux sessions.
# Non-interactive invocations and commands already inside tmux run normally.
_chunkian_harness_launcher() {
  local harness="$1"
  shift

  if [[ -n "$TMUX" || ! -o interactive || ! -t 0 || ! -t 1 ]]; then
    command "$harness" "$@"
    return
  fi

  local choice
  choice=$(whiptail \
    --title "Launch ${harness}" \
    --menu "This harness is not running in tmux. Where should it run?" \
    12 76 2 \
    tmux "Start in a new tmux session (recommended)" \
    terminal "Continue in the current terminal" \
    3>&1 1>&2 2>&3) || return 130

  if [[ "$choice" == terminal ]]; then
    command "$harness" "$@"
    return
  fi

  local executable session shell_command arg
  executable=$(whence -p "$harness") || return
  session="${harness}-$(date +%Y%m%d-%H%M%S)"
  shell_command="${(q)executable}"
  for arg in "$@"; do
    shell_command+=" ${(q)arg}"
  done

  tmux new-session -s "$session" -c "$PWD" "$shell_command"
}

pi() {
  _chunkian_harness_launcher pi "$@"
}

claude() {
  _chunkian_harness_launcher claude "$@"
}
