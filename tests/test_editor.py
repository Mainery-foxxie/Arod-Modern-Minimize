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

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


class EditorTest(unittest.TestCase):
    def test_icon_distributions(self):
        self.assertTrue((ROOT / 'Icons.luau').is_file(), 'Missing standalone icon module')
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run([sys.executable, ROOT / 'build_icons.py', folder], check=True)
            for name in ('Icons.luau', 'Arod.luau'):
                self.assertEqual((Path(folder) / name).read_bytes(), (ROOT / name).read_bytes(), name)

    def test_image_manifest(self):
        assets = ROOT / 'assets'
        images = json.loads((assets / 'manifest.json').read_text('utf8'))['images']
        self.assertEqual(set(images), {'Ember.png', 'ThemeBanners.png', 'MidnightPeaks.png', 'ProfilePeaks.png'})
        self.assertFalse(list(assets.rglob('*.gif')))
        for filename, spec in images.items():
            with self.subTest(filename=filename):
                path = assets / 'images' / filename
                self.assertTrue(path.is_file(), path)
                data = path.read_bytes()
                self.assertEqual(hashlib.sha256(data).hexdigest(), spec['sha256'])
                self.assertTrue(spec['url'].endswith('/assets/images/' + filename), spec['url'])
                if filename != 'ProfilePeaks.png':
                    self.assertEqual(data, (assets / filename).read_bytes())

    def test_profile_scenes(self):
        folder = ROOT / 'assets/images'
        self.assertTrue((folder / 'ProfilePeaks.png').is_file(), 'missing time-of-day artwork')
        with Image.open(folder / 'ProfilePeaks.png') as sheet, Image.open(folder / 'MidnightPeaks.png') as night:
            self.assertEqual(sheet.size, (816, 664))
            frames = [sheet.crop((0, y, 816, y + 166)).convert('RGB').tobytes() for y in range(0, 664, 166)]
            self.assertEqual(len(set(frames)), 4)
            self.assertTrue(frames[3] == night.convert('RGB').tobytes(), 'night artwork changed')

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
        self.assertIn('ProfilePeaks', items, 'Studio needs the profile scenes with HTTP disabled')
        for key in ('ThemeBanners', 'Ember', 'ProfilePeaks'):
            with Image.open(assets / (key + '.png')) as image:
                self.assertEqual(pixels(value(items[key])), image.convert('RGBA').tobytes())
        self.assertTrue({'Lanterns', 'GIF'}.isdisjoint(items))


if __name__ == '__main__':
    unittest.main()
