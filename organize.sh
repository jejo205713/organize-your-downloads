#!/usr/bin/env bash
#
# Downloads Organizer v3
# SAFETY: processes only non-hidden regular files directly inside TARGET_DIR.
# Never descends into directories (hidden or visible), follows no symlinks,
# and leaves hidden root-level files untouched.
#
# Usage:
#   organize.sh [--dry-run|-n] [DIRECTORY]
#   organize.sh --help

set -uo pipefail

PROGRAM_NAME="${0##*/}"
TARGET_DIR="${HOME}/Downloads"
DRY_RUN=0
LOG_NAME=".organizer-mv.log"

usage() {
    cat <<EOF
$PROGRAM_NAME - safely organize top-level files only

Usage:
  $PROGRAM_NAME [--dry-run|-n] [DIRECTORY]
  $PROGRAM_NAME --help

Options:
  -n, --dry-run   Preview moves without changing files or creating folders
  -h, --help      Show this help

Safety rules:
  - Only regular files directly inside DIRECTORY are considered.
  - No subdirectories are entered, including hidden directories such as .nsfw.
  - Hidden files and symlinks are left untouched.
  - Unknown extensions are left untouched.
  - Existing files are never overwritten.
EOF
}

# Parse options and at most one positional directory.
directory_seen=0
while (($#)); do
    case "$1" in
        -n|--dry-run) DRY_RUN=1; shift ;;
        -h|--help) usage; exit 0 ;;
        --) shift; break ;;
        -*)
            printf 'ERROR: Unknown option: %s\n' "$1" >&2
            usage >&2
            exit 2
            ;;
        *)
            if ((directory_seen)); then
                printf 'ERROR: Only one directory may be supplied.\n' >&2
                exit 2
            fi
            TARGET_DIR="$1"
            directory_seen=1
            shift
            ;;
    esac
done
if (($#)); then
    if ((directory_seen == 0)) && [[ "$1" != -* ]]; then
        TARGET_DIR="$1"
        shift
    fi
    if (($#)); then
        printf 'ERROR: Unexpected extra arguments.\n' >&2
        exit 2
    fi
fi

if [[ ! -d "$TARGET_DIR" ]]; then
    printf 'ERROR: Target directory does not exist: %s\n' "$TARGET_DIR" >&2
    exit 1
fi
if ! TARGET_DIR="$(cd -- "$TARGET_DIR" 2>/dev/null && pwd -P)"; then
    printf 'ERROR: Cannot access target directory.\n' >&2
    exit 1
fi

LOG_FILE="$TARGET_DIR/$LOG_NAME"

log() {
    local msg="$1"
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$msg" >> "$LOG_FILE"
}

category_for() {
    local lower="${1,,}"
    case "$lower" in
        *.tar.gz|*.tgz|*.tar.bz2|*.tbz2|*.tar.xz|*.txz|*.tar.zst) printf ZIP ;;
        *.pdf) printf pdf ;;
        *.ppt|*.pptx) printf pptx ;;
        *.doc|*.docx) printf docx ;;
        *.ipynb) printf notebooks ;;
        *.pkl|*.pickle|*.joblib|*.onnx|*.h5|*.hdf5|*.keras|*.pt|*.pth|*.ckpt|*.safetensors|*.tflite|*.pb|*.model) printf ML-Models ;;
        *.csv|*.tsv|*.xls|*.xlsx|*.parquet|*.feather|*.arrow|*.npy|*.npz|*.mat) printf datasets ;;
        *.png|*.jpg|*.jpeg|*.gif|*.svg|*.webp|*.bmp|*.tif|*.tiff|*.ico|*.heic|*.avif) printf images ;;
        *.mp4|*.mkv|*.avi|*.mov|*.webm|*.m4v|*.mpeg|*.mpg) printf MP4 ;;
        *.iso) printf iso ;;
        *.zip|*.7z|*.rar|*.tar|*.gz|*.bz2|*.xz|*.zst) printf ZIP ;;
        *.deb|*.rpm|*.appimage|*.apk) printf installation-files ;;
        *.py|*.sh|*.bash|*.zsh|*.js|*.mjs|*.cjs|*.ts|*.jsx|*.tsx|*.html|*.htm|*.css|*.scss|*.sass|*.less|*.c|*.h|*.cc|*.cpp|*.hpp|*.java|*.go|*.rs|*.rb|*.php|*.pl|*.lua|*.sql|*.ps1|*.bat|*.psm1|*.swift|*.kt|*.kts|*.r|*.scala|*.vue|*.svelte) printf source-code ;;
        *) return 1 ;;
    esac
}

unique_destination() {
    local dir="$1" filename="$2" stem ext candidate n
    candidate="$dir/$filename"
    if [[ ! -e "$candidate" && ! -L "$candidate" ]]; then
        printf '%s' "$candidate"
        return
    fi
    if [[ "$filename" == *.* && "$filename" != .* ]]; then
        stem="${filename%.*}"
        ext=".${filename##*.}"
    else
        stem="$filename"
        ext=""
    fi
    n=1
    while :; do
        candidate="$dir/${stem} (${n})${ext}"
        if [[ ! -e "$candidate" && ! -L "$candidate" ]]; then
            printf '%s' "$candidate"
            return
        fi
        n=$((n + 1))
    done
}

if (( ! DRY_RUN )); then
    if ! touch -- "$LOG_FILE"; then
        printf 'ERROR: Cannot write log file: %s\n' "$LOG_FILE" >&2
        exit 1
    fi
    log "========== Organizer v3 started =========="
else
    printf 'DRY RUN: no files will be moved and no folders created.\n'
fi

printf 'Target: %s\n' "$TARGET_DIR"
printf 'Safety: top-level non-hidden regular files only; no directory traversal.\n\n'

moved=0 planned=0 untouched=0 errors=0

# -maxdepth 1 is the key boundary: find never enters any child directory.
# -type f excludes directories and symlinks; the name filter excludes dotfiles.
while IFS= read -r -d '' source_file; do
    filename="${source_file##*/}"

    # Defensive checks: only direct children, non-hidden names, regular files.
    [[ "$filename" == .* ]] && { untouched=$((untouched + 1)); continue; }
    [[ -f "$source_file" && ! -L "$source_file" ]] || {
        untouched=$((untouched + 1))
        continue
    }

    if ! category="$(category_for "$filename")"; then
        untouched=$((untouched + 1))
        continue
    fi

    destination_dir="$TARGET_DIR/$category"
    if (( ! DRY_RUN )); then
        if ! mkdir -p -- "$destination_dir"; then
            printf 'ERROR: Cannot create folder: %s\n' "$destination_dir" >&2
            log "ERROR: Cannot create folder '$category' for '$filename'"
            errors=$((errors + 1))
            continue
        fi
    fi

    destination_file="$(unique_destination "$destination_dir" "$filename")"
    relative_destination="${destination_file#"$TARGET_DIR"/}"

    if (( DRY_RUN )); then
        printf 'WOULD MOVE: %s -> %s\n' "$filename" "$relative_destination"
        planned=$((planned + 1))
    elif mv --no-clobber -- "$source_file" "$destination_file"; then
        # GNU mv --no-clobber may return success without moving if a race
        # creates the destination; verify the source disappeared.
        if [[ ! -e "$source_file" && ! -L "$source_file" ]]; then
            printf 'MOVED: %s -> %s\n' "$filename" "$relative_destination"
            log "MOVED: '$filename' -> '$relative_destination'"
            moved=$((moved + 1))
        else
            printf 'SKIPPED: destination appeared; source retained: %s\n' "$filename"
            log "SKIPPED: destination collision; source retained '$filename'"
            untouched=$((untouched + 1))
        fi
    else
        printf 'ERROR: Failed to move: %s\n' "$filename" >&2
        log "ERROR: Failed to move '$filename' to '$relative_destination'"
        errors=$((errors + 1))
    fi
done < <(find "$TARGET_DIR" -mindepth 1 -maxdepth 1 -type f ! -name '.*' -print0)

if (( DRY_RUN )); then
    printf '\nDry run complete: %d planned, %d untouched.\n' "$planned" "$untouched"
    printf 'Run without --dry-run to apply.\n'
    exit 0
fi

log "Completed: moved=$moved untouched=$untouched errors=$errors"
log "========== Organizer v3 finished =========="
printf '\nFinished: %d moved, %d untouched, %d errors.\n' "$moved" "$untouched" "$errors"
printf 'Log: %s\n' "$LOG_FILE"
(( errors == 0 )) || exit 1
exit 0
