#!/usr/bin/env bash
# Copy the templates for one project type into a repo. Existing files are never changed.
# Usage: scaffold.sh --type service|webapp|android|ios --name NAME --owner OWNER
#                    [--dir DIR] [--standards OWNER/REPO]
set -euo pipefail

usage() { sed -n '3,4s/^# //p' "$0" >&2; exit 2; }
type='' name='' owner='' dir='.' standards=''
while (($#)); do
  (($# >= 2)) || usage
  case $1 in
    --type) type=$2 ;;
    --name) name=$2 ;;
    --owner) owner=$2 ;;
    --dir) dir=$2 ;;
    --standards) standards=$2 ;;
    *) usage ;;
  esac
  shift 2
done
standards=${standards:-$owner/dev-standards}
case $type in service | webapp | android | ios) ;; *) usage ;; esac
ok='^[A-Za-z0-9][A-Za-z0-9._-]*$'
[[ $name =~ $ok && $owner =~ $ok && $standards =~ ^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$ ]] || {
  echo "Bad or missing --name, --owner or --standards" >&2; exit 2; }

templates=$(cd "$(dirname "$0")/../templates" && pwd)
mkdir -p "$dir"
# Starter code only goes into a repo that has no Go module yet.
starter=yes
[[ -e $dir/go.mod ]] && starter=no

copy_tree() {
  local src=$1 file rel dest text
  while IFS= read -r -d '' file; do
    rel=${file#"$src"/}
    case $rel in
      COMMANDS.md) continue ;;
      cmd/*) [[ $starter = yes ]] || continue ;;
    esac
    rel=${rel%.tmpl}
    [[ $rel = gitignore ]] && rel=.gitignore
    dest=$dir/$rel
    if [[ -e $dest || -L $dest ]]; then
      echo "kept     $rel"
      continue
    fi
    text=$(<"$file")
    text=${text//__COMMANDS__/"$(<"$templates/$type/COMMANDS.md")"}
    text=${text//__STANDARDS__/"$standards"}
    text=${text//__OWNER__/"$owner"}
    text=${text//__NAME__/"$name"}
    mkdir -p "$(dirname "$dest")"
    printf '%s\n' "$text" > "$dest"
    echo "created  $rel"
  done < <(find "$src" -type f -print0 | sort -z)
}
copy_tree "$templates/common"
copy_tree "$templates/$type"
