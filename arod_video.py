"""Convert Arod's queued MP4 and WebM files to short, silent GIFs locally."""
import argparse
from contextlib import suppress
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time


def convert(job, ffmpeg):
    if job.is_symlink() or job.stat().st_size > 72:
        raise ValueError('Invalid request')
    match = re.fullmatch(rb'([a-f0-9]{64})\.(mp4|webm)', job.read_bytes())
    if not match:
        raise ValueError('Invalid request')
    digest, ext = (s.decode('ascii') for s in match.groups())
    media = job.parent.parent / 'media'
    source = media / (digest[:16] + '.' + ext)
    if source.is_symlink() or source.resolve().parent != media.resolve() or source.stat().st_size > 24 * 1024**2:
        raise ValueError('Invalid media file')
    data = source.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError('Incomplete video')
    # Only decode the requested container in a private, seekable file. Never open a URL.
    with tempfile.TemporaryDirectory() as temp:
        video = Path(temp) / ('video.' + ext)
        video.write_bytes(data)
        command = [ffmpeg, '-nostdin', '-v', 'error', '-protocol_whitelist', 'file',
                   '-f', 'mov' if ext == 'mp4' else 'matroska', '-max_pixels', '8388608',
                   '-threads', '2', '-t', '8', '-i', video, '-map', '0:v:0', '-an', '-sn', '-dn',
                   '-frames:v', '96', '-filter_threads', '2', '-vf',
                   'fps=12,scale=320:200:force_original_aspect_ratio=decrease,setsar=1,'
                   'split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer',
                   '-loop', '0', '-f', 'gif', 'pipe:1']
        output = subprocess.run(command, check=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                timeout=18, creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0)).stdout
    if not output.startswith(b'GIF8') or len(output) > 5 * 1024**2:
        raise ValueError('Invalid or oversized loop')
    with tempfile.NamedTemporaryFile(dir=job.parent, delete=False) as dest:
        dest.write(output)
    os.replace(dest.name, job.with_suffix('.gif'))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, help='Arod folder inside the Real workspace')
    parser.add_argument('--once', action='store_true', help='Process the current queue and exit')
    args = parser.parse_args()
    ffmpeg = os.getenv('AROD_FFMPEG') or shutil.which('ffmpeg')
    if not ffmpeg or not Path(ffmpeg).is_file():
        parser.error('Install FFmpeg on PATH or set AROD_FFMPEG to its executable.')
    if not args.root and not os.getenv('LOCALAPPDATA'):
        parser.error('Supply --root with the path to the Arod workspace folder.')
    folder = (args.root or Path(os.environ['LOCALAPPDATA']) / 'Real/workspace/Arod') / 'loops'
    folder.mkdir(parents=True, exist_ok=True)
    print('Arod video converter ready. Close this window or press Ctrl+C to stop.', flush=True)
    while True:
        for job in folder.glob('*.request'):
            if not re.fullmatch('[0-9a-f]{64}', job.stem) or not job.is_file():
                continue
            try:
                if not job.with_suffix('.gif').is_file():
                    convert(job, ffmpeg)
                    print('Loop ready:', job.stem[:8], flush=True)
            except (OSError, ValueError, subprocess.SubprocessError) as exc:
                print('Conversion failed:', job.stem[:8], type(exc).__name__, flush=True)
            finally:
                # Windows may still hold the request open. Retry cleanup on the next scan.
                with suppress(PermissionError):
                    job.unlink(missing_ok=True)
        if args.once:
            return
        time.sleep(.5)


if __name__ == '__main__':
    try:
        main()
    except KeyboardInterrupt:
        pass
