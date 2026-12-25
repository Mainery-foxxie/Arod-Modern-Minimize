"""Check the downloadable demo against the reviewed sources and images."""
import base64
import hashlib
import json
import subprocess
import sys
import tempfile
import unittest
from compression import zstd
from pathlib import Path
from xml.etree import ElementTree as ET

from PIL import Image, ImageSequence

ROOT = Path(__file__).resolve().parents[1]


class EditorTest(unittest.TestCase):
    def test_image_manifest(self):
        assets = ROOT / 'assets'
        images = json.loads((assets / 'manifest.json').read_text('utf8'))['images']
        self.assertEqual(set(images), {'Ember.png', 'ThemeBanners.png', 'Lanterns.gif', 'Lanterns-Wallpaper.gif'})
        for filename, spec in images.items():
            with self.subTest(filename=filename):
                path = assets / 'images' / filename
                self.assertTrue(path.is_file(), path)
                data = path.read_bytes()
                self.assertEqual(hashlib.sha256(data).hexdigest(), spec['sha256'])
                self.assertTrue(spec['url'].endswith('/assets/images/' + filename), spec['url'])
                self.assertEqual(data, (assets / filename).read_bytes())

    def test_real_distribution(self):
        script = ROOT / 'ArodReal.luau'
        self.assertTrue(script.is_file(), 'Missing single-file Real editor')
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder) / script.name
            subprocess.run([sys.executable, ROOT / 'build_real.py', out], check=True)
            self.assertEqual(out.read_bytes(), script.read_bytes())

    def test_public_demo(self):
        root = ET.parse(ROOT / 'ArodEditor.rbxlx').getroot()
        items = {node.get('referent'): node for node in root.iter('Item')}
        self.assertEqual(len(items), len(root.findall('.//Item')))
        sources = [s.text for s in root.findall('.//ProtectedString[@name="Source"]')]
        expected = [ROOT / 'Arod.luau', *ROOT.glob('editor/*.luau'), ROOT / 'tests/StudioTests.luau']
        expected_sources = {p.read_text('utf8') for p in expected}
        for name in ('Appearance', 'ReopenMedia'):
            path = ROOT / 'assets/settings' / (name + '.luau')
            self.assertTrue(path.is_file(), path)
            source = path.read_text('utf8')
            self.assertEqual(items[name].findtext('Properties/ProtectedString[@name="Source"]'), source)
            expected_sources.add(source)
        self.assertEqual(set(sources), expected_sources)
        self.assertEqual(items['ModernDemo'].get('class'), 'LocalScript')
        self.assertEqual(items['HttpService'].findtext('Properties/bool[@name="HttpEnabled"]'), 'false')

        def value(node):
            return node.findtext('Properties/string[@name="Value"]')

        def pixels(encoded):
            return zstd.decompress(base64.b64decode(encoded, validate=True))

        assets = ROOT / 'assets/images'
        for key in ('ThemeBanners', 'Ember'):
            with Image.open(assets / (key + '.png')) as image:
                self.assertEqual(pixels(value(items[key])), image.convert('RGBA').tobytes())
        self.assertEqual(base64.b64decode(value(items['Lanterns'])), (assets / 'Lanterns.gif').read_bytes())
        frames = items['GIF'].findall('Item')
        with Image.open(assets / 'Lanterns-Wallpaper.gif') as image:
            self.assertEqual(len(frames), image.n_frames)
            for item, frame in zip(frames, ImageSequence.Iterator(image)):
                ms, encoded = value(item).split(':', 1)
                self.assertEqual(int(ms), frame.info['duration'])
                self.assertEqual(pixels(encoded), frame.convert('RGBA').tobytes())


if __name__ == '__main__':
    unittest.main()
