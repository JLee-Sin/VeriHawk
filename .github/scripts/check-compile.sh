#!/usr/bin/env bash
# Fails if any Python, JavaScript, Vim or shell file in the repo has a syntax error.
# Vim has no separate compile step, so Vim files are sourced, which runs their top-level code.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

compile() {
  case $1 in
    *.py) python3 -I -c 'import sys; compile(open(sys.argv[1], "rb").read(), sys.argv[1], "exec")' "$1" ;;
    *.js | *.mjs) node --check "$1" ;;
    *.sh) bash -n "$1" ;;
    *.vim)
      # shellcheck disable=SC2016 # $VIM_FILE is expanded by Vim, not the shell.
      VIM_FILE=$1 vim -Nu NONE -i NONE -es --cmd 'set runtimepath^=.' \
        -c 'try | execute "source" fnameescape($VIM_FILE) | catch | call writefile([v:throwpoint, v:exception], "/dev/stderr", "a") | cquit | endtry' \
        -c 'qall!'
      ;;
  esac
}

checked=0 failed=0
while IFS= read -r -d '' file; do
  [[ -f $file ]] || continue
  checked=$((checked + 1))
  if ! compile "$file" </dev/null; then
    echo "::error file=$file::$file does not compile."
    failed=$((failed + 1))
  fi
done < <(git ls-files -z --cached --others --exclude-standard -- '*.py' '*.js' '*.mjs' '*.vim' '*.sh')

echo "Checked $checked files, $failed failed."
((failed == 0))
