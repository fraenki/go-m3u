#!/bin/sh
# go-m3u.sh - Create m3u playlists from directories containing audio files

# =============================================================================
# Configuration
# =============================================================================

# Debug mode (set to 1 to enable)
: ${DEBUG:="0"}

# Minimum file size in kilobytes
: ${MIN_SIZE_KB:="200"}

# File extensions to ignore (space-separated, lowercase)
: ${IGNORE_EXTENSIONS:="7z avi bak bin bmp csv dll dmg docx exe flv gif gz htm html img ini iso jpg jpeg json mkv mov mp4 ods odt ogg pdf php png rar svg tar tgz tiff txt webm wmv xls zip"}

# Folder names to ignore (space-separated, lowercase, partial match)
: ${IGNORE_FOLDERS:=".bundle .git cache mnt pkg tmp"}

# Valid audio MIME patterns from file command (space-separated)
: ${AUDIO_PATTERNS:="Audio MPEG FLAC Vorbis AAC AIFF WAVE PCM Ogg"}

# =============================================================================
# Functions
# =============================================================================

usage() {
    printf "Usage: %s <directory> [directory ...]\n" "$(basename "$0")"
    exit 1
}

debug() {
    [ "$DEBUG" = 1 ] && printf "[DEBUG] %s\n" "$1" >&2;
}

# Detect stat syntax (GNU vs BSD)
detect_stat() {
    if stat --version >/dev/null 2>&1; then
        STAT_CMD="stat -c %s"
    else
        STAT_CMD="stat -f %z"
    fi
}

# Check if extension is in ignore list
is_ignored_extension() {
    _ext=$(printf "%s" "${1##*.}" | tr '[:upper:]' '[:lower:]')
    for _ign in $IGNORE_EXTENSIONS; do
        [ "$_ext" = "$_ign" ] && return 0
    done
    return 1
}

# Check if path contains ignored folder
has_ignored_folder() {
    _path_lower=$(printf "%s" "$1" | tr '[:upper:]' '[:lower:]')
    for _folder in $IGNORE_FOLDERS; do
        case "$_path_lower" in
            *"/$_folder/"*|*"/$_folder") return 0 ;;
        esac
    done
    return 1
}

# Check if file is valid audio using file command
is_audio_file() {
    _filetype=$(file -b "$1" 2>/dev/null)
    for _pattern in $AUDIO_PATTERNS; do
        case "$_filetype" in
            *"$_pattern"*) return 0 ;;
        esac
    done
    return 1
}

# Check minimum file size
check_min_size() {
    _size=$($STAT_CMD "$1" 2>/dev/null) || return 1
    [ "$_size" -ge $((MIN_SIZE_KB * 1024)) ]
}

# Process a single directory
process_directory() {
    _dir="$1"
    _playlist="${_dir##*/}.m3u"
    _found=0
    _ignored=0
    _entries=""

    printf "Scanning folder %s...\n" "$_dir"

    find "$_dir" -type f 2>/dev/null | while IFS= read -r _file; do
        # Skip files with ignored extensions
        if is_ignored_extension "$_file"; then
            _ignored=$((_ignored + 1))
            debug "Ignored (extension): $_file"
            continue
        fi

        # Skip files in ignored folders
        if has_ignored_folder "$_file"; then
            _ignored=$((_ignored + 1))
            debug "Ignored (folder): $_file"
            continue
        fi

        # Check minimum size
        if ! check_min_size "$_file"; then
            _ignored=$((_ignored + 1))
            debug "Ignored (size): $_file"
            continue
        fi

        # Verify it is actually an audio file
        if ! is_audio_file "$_file"; then
            _ignored=$((_ignored + 1))
            debug "Ignored (not audio): $_file"
            continue
        fi

        # Valid audio file
        printf "%s\n" "$_file"
    done > "/tmp/go-m3u-$$-entries"

    # Count results
    if [ -s "/tmp/go-m3u-$$-entries" ]; then
        _found=$(wc -l < "/tmp/go-m3u-$$-entries")
    else
        _found=0
    fi

    # Count ignored (rescan for accurate count)
    _total=$(find "$_dir" -type f 2>/dev/null | wc -l)
    _ignored=$((_total - _found))

    printf "Found %d music files\n" "$_found"
    printf "Ignored %d files\n" "$_ignored"

    # Only write playlist if entries exist
    if [ "$_found" -gt 0 ]; then
        mv "/tmp/go-m3u-$$-entries" "$_playlist"
        printf "Created playlist %s\n" "$_playlist"
    else
        rm -f "/tmp/go-m3u-$$-entries"
        printf "No audio files found, playlist not created\n"
    fi
}

# =============================================================================
# Main
# =============================================================================

# Check arguments
[ $# -eq 0 ] && usage

detect_stat

# Process each directory
for dir in "$@"; do
    # Verify directory exists
    if [ ! -d "$dir" ]; then
        printf "Error: Directory '%s' does not exist\n" "$dir" >&2
        continue
    fi

    process_directory "$dir"
done

# Cleanup
rm -f "/tmp/go-m3u-$$-entries"
