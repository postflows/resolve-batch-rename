# Batch Rename

> Part of [PostFlows](https://github.com/postflows) toolkit for DaVinci Resolve

Batch rename clips and timelines in the Media Pool (replace, add prefix/suffix, remove chars, custom numbering, restore from filename).

## What it does

Apply to selected clips, current bin, or all clips. **In-UI clip list**: sort by metadata (Clip Name, File Name, Duration, dates, etc.), apply sort (A→Z / Z→A), configure visible columns (⚙), move clips up/down to reorder before renaming. Operations: Find & Replace (case-sensitive option), Add Text (before/after + optional date), Remove characters (start/end), Custom name with sequential number (prefix/suffix options), Restore original filenames. Settings: include subfolders, skip timelines.

## Requirements

- DaVinci Resolve 20+ (Studio Version)
- Open project with Media Pool

## Installation

Copy the script to:

- **macOS:** `~/Library/Application Support/Blackmagic Design/DaVinci Resolve/Fusion/Scripts/`
- **Windows:** `C:\ProgramData\Blackmagic Design\DaVinci Resolve\Fusion\Scripts\`

## Usage

Run script, choose tab (Replace, Add Text, Remove, Custom, Restore), set Apply To and options, click Apply.

## License

MIT © PostFlows
