# go-m3u

#### Table of Contents

1. [About](#about)
2. [Usage](#usage)

## About

A shell script that recursively scans music folders for audio files. It supports filtering by file type, file size and folder name. Great for generating m3u playlists from music archives.

## Usage

Run the script and pass your music folder as an argument:

```
$ go-m3u.sh my_music
Scanning folder my_music...
Found 36 music files
Ignored 3 files
Created playlist my_music.m3u
```

When providing more than one folder, a unique playlist is generated for each of them:

```
$ go-m3u.sh my_music more_music                                        
Scanning folder my_music...
[DEBUG] Ignored (not audio): my_music/garbage.mp3
[DEBUG] Ignored (size): my_music/too_small.mp3
[DEBUG] Ignored (extension): my_music/archive.tgz
Found 36 music files
Ignored 3 files
Created playlist my_music.m3u
Scanning folder more_music...
[DEBUG] Ignored (folder): more_music/tmp/_partial.mp3
Found 70 music files
Ignored 1 files
Created playlist more_music.m3u
```

This example also demonstrates the additional output when setting DEBUG=1 in the script's configuration section.
