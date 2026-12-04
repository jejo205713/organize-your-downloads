# Organize Your Downloads

A small, safe Bash utility that sorts files in your `~/Downloads` folder into folders by file type.

**Safety first:** it only processes regular files directly inside the target directory. It does not enter subdirectories (hidden or visible), does not move hidden files, and does not follow symlinks. Your `.nsfw`, `Telegram`, project folders, and other directories are left alone.

## Features

- Organizes files by extension into predictable folders.
- `--dry-run` previews every proposed move before anything changes.
- Never intentionally overwrites an existing file; duplicate names get a numbered suffix.
- Leaves hidden files, symlinks, directories, and unknown extensions untouched.
- Records successful moves and errors in `.organizer-mv.log` inside the target directory.
- Can organize the default `~/Downloads` folder or another directory you specify.
- No Python packages or external dependencies required.

## File categories

| Destination folder | File types |
|---|---|
| `pdf/` | PDF documents |
| `pptx/` | PPT and PPTX presentations |
| `docx/` | DOC and DOCX documents |
| `installation-files/` | DEB, RPM, AppImage, APK |
| `MP4/` | MP4, MKV, AVI, MOV, WebM, M4V, MPEG, MPG |
| `iso/` | ISO images |
| `ZIP/` | ZIP, 7Z, RAR, TAR, GZ, BZ2, XZ, ZST and common TAR compounds |
| `images/` | PNG, JPG, JPEG, GIF, SVG, WEBP, BMP, TIFF, ICO, HEIC, AVIF |
| `notebooks/` | IPYNB notebooks |
| `ML-Models/` | PKL, PICKLE, JOBLIB, ONNX, H5, HDF5, KERAS, PT, PTH, CKPT, SAFETENSORS, TFLITE, PB, MODEL |
| `datasets/` | CSV, TSV, XLS, XLSX, PARQUET, FEATHER, ARROW, NPY, NPZ, MAT |
| `source-code/` | Common programming and scripting source files |

Anything not matched remains where it is. The categories are intentionally simple and can be edited in `organize.sh`.

## Requirements

- Linux or another Unix-like environment with Bash 4+.
- GNU `find`, `mv`, and standard command-line utilities.

Tested for the Parrot OS / Debian-style Linux workflow.

## Installation

### Option 1: Clone from GitHub

```bash
git clone https://github.com/jejo205713/organize-your-downloads.git
cd organize-your-downloads

mkdir -p "$HOME/.local/bin"
install -m 755 organize.sh "$HOME/.local/bin/organize-downloads"
```

Make sure `~/.local/bin` is in your `PATH`. For Bash, add this once if it is not already present:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
source "$HOME/.bashrc"
```

Verify the installation:

```bash
organize-downloads --help
```

### Option 2: Install directly from the downloaded script

Download `organize.sh` from this repository, then run:

```bash
mkdir -p "$HOME/.local/bin"
install -m 755 organize.sh "$HOME/.local/bin/organize-downloads"
```

## Usage

**Always preview first:**

```bash
organize-downloads --dry-run
```

If the preview looks correct, apply the moves:

```bash
organize-downloads
```

Organize a different directory:

```bash
organize-downloads --dry-run "$HOME/Desktop/to-sort"
organize-downloads "$HOME/Desktop/to-sort"
```

Show help:

```bash
organize-downloads --help
```

## Uninstall

```bash
rm -f "$HOME/.local/bin/organize-downloads"
```

This removes the command only. It does not delete your organized files, category folders, or movement log.

## Safety model

The script uses a top-level-only `find` scan (`-mindepth 1 -maxdepth 1 -type f`) and excludes dotfiles. It does not recursively inspect folders. It does not follow symlinks. Existing destination names are checked and a numbered filename is selected instead of replacing an existing file.

The organizer moves files; it does not delete them. Still, review the dry-run output before running it on important directories and keep backups of important data.

## Contributing

Issues and pull requests are welcome. If you add file extensions, preserve the top-level-only scan and hidden-file protections.

## License

MIT. See [LICENSE](LICENSE).
