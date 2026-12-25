"""Exercise the optional video converter with generated, silent clips only."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
FFMPEG = os.environ.get('AROD_FFMPEG') or shutil.which('ffmpeg')


class RequestCleanupTest(unittest.TestCase):
    def test_locked_request_does_not_stop_the_converter(self):
        import importlib.util
        spec = importlib.util.spec_from_file_location('arod_video', ROOT / 'arod_video.py')
        helper = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(helper)
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp) / 'loops'
            folder.mkdir()
            for key in 'ab':
                (folder / (key*64 + '.request')).write_text('test')
            with patch.object(sys, 'argv', ['arod_video.py', '--once', '--root', tmp]), \
                    patch.dict(os.environ, AROD_FFMPEG=sys.executable), \
                    patch.object(Path, 'unlink', side_effect=PermissionError), \
                    patch.object(helper, 'convert') as convert:
                helper.main()
                self.assertEqual(convert.call_count, 2)


@unittest.skipUnless(FFMPEG, 'Set AROD_FFMPEG or put ffmpeg on PATH')
class VideoTest(unittest.TestCase):
    def test_silent_loops_and_invalid_jobs(self):
        helper = ROOT / 'arod_video.py'
        self.assertTrue(helper.is_file(), 'Missing local Arod video converter')
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            media, loops = root / 'media', root / 'loops'
            media.mkdir()
            loops.mkdir()
            jobs = []
            for ext, encoder in [('mp4', 'libx264'), ('webm', 'libvpx')]:
                clip = root / ('sample.' + ext)
                subprocess.run([FFMPEG, '-v', 'error', '-f', 'lavfi', '-i',
                                'testsrc2=size=360x216:rate=12:duration=1', '-an', '-c:v', encoder, clip], check=True)
                digest = hashlib.sha256(clip.read_bytes()).hexdigest()
                clip.rename(media / (digest[:16] + '.' + ext))
                job = loops / (hashlib.sha256(ext.encode()).hexdigest() + '.request')
                job.write_text(digest + '.' + ext)
                jobs.append(job)
            invalid = loops / ('f'*64 + '.request')
            invalid.write_text('../not-a-media-file.mp4')
            subprocess.run([sys.executable, helper, '--once', '--root', root], check=True)
            for job in jobs:
                self.assertFalse(job.exists())
                with Image.open(job.with_suffix('.gif')) as image:
                    self.assertTrue(2 <= image.n_frames <= 96)
                    self.assertEqual(image.info['loop'], 0)
                    self.assertLessEqual(image.width * image.height * image.n_frames, 6400000)
                    first = image.convert('RGB').tobytes()
                    image.seek(image.n_frames - 1)
                    self.assertNotEqual(first, image.convert('RGB').tobytes())
            self.assertFalse(invalid.with_suffix('.gif').exists())
            self.assertFalse(invalid.exists())
