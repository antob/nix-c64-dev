{ pkgs, template }:

pkgs.writeShellApplication {
  name = "c64-dev-sync";
  runtimeInputs = with pkgs; [
    coreutils
    diffutils
    findutils
  ];
  text = ''
    template=${template}
    usage() {
      echo "Usage: c64-dev-sync [--check | --yes]"
      echo "Compare the project's template files with the ones in the locked c64-dev flake."
      echo "  (none)   show each difference and ask before overwriting"
      echo "  --check  list differences only, exit 1 when there are any"
      echo "  --yes    overwrite all differing files without asking"
    }

    mode=ask
    case "''${1:-}" in
      "") ;;
      --check) mode=check ;;
      --yes) mode=yes ;;
      *) usage; exit 2 ;;
    esac

    # src/ and skills/ belong to the project.
    files=$(cd "$template" && find . -type f ! -path './src/*' ! -path './skills/*' | sed 's|^\./||' | sort)

    drift=0
    for f in $files; do
      if [ ! -e "$f" ]; then
        status=missing
      elif cmp -s "$template/$f" "$f"; then
        continue
      else
        status=differs
      fi
      drift=1
      echo "== $f ($status)"
      [ "$mode" = check ] && continue
      if [ "$status" = differs ]; then
        diff -u --label "project/$f" --label "template/$f" "$f" "$template/$f" || true
      fi
      if [ "$mode" = yes ]; then
        answer=y
      else
        read -r -p "Overwrite $f with the template version? [y/N/q] " answer || answer=q
      fi
      case "$answer" in
        y | Y)
          mkdir -p "$(dirname "$f")"
          cp --no-preserve=mode "$template/$f" "$f"
          echo "updated $f"
          ;;
        q | Q) exit 1 ;;
      esac
    done

    if [ "$drift" = 0 ]; then
      echo "Template files are up to date."
    elif [ "$mode" = check ]; then
      exit 1
    fi
  '';
}
