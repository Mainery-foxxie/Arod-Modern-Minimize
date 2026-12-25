"""Build a fresh Studio demo with local scripts and verified artwork (Python 3.14+, Pillow)."""
import argparse
import base64
import hashlib
import io
import json
import urllib.request
from compression import zstd
from pathlib import Path
from xml.etree import ElementTree as ET

from PIL import Image, ImageSequence

ROOT = Path(__file__).resolve().parent
BASE = 'https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/images/'


def asset(name, spec, download):
    url = BASE + name
    if spec['url'] != url:
        raise ValueError(f'Unexpected asset URL for {name}')
    if download:
        with urllib.request.urlopen(url, timeout=30) as response:
            data = response.read(spec['bytes'] + 1)
    else:
        data = (ROOT / 'assets/images' / name).read_bytes()
    if len(data) != spec['bytes'] or hashlib.sha256(data).hexdigest() != spec['sha256']:
        raise ValueError(f'Artwork failed verification: {name}')
    return data


def item(parent, kind, name, *, ref=None, source=None, value=None):
    node = ET.SubElement(parent, 'Item', {'class': kind, 'referent': ref or name})
    props = ET.SubElement(node, 'Properties')
    ET.SubElement(props, 'string', name='Name').text = name
    if source:
        ET.SubElement(props, 'ProtectedString', name='Source').text = (ROOT / source).read_text('utf8')
    if value is not None:
        ET.SubElement(props, 'string', name='Value').text = value
    return node


def pack(image):
    return base64.b64encode(zstd.compress(image.convert('RGBA').tobytes())).decode('ascii')


def build(download):
    specs = json.loads((ROOT / 'assets/manifest.json').read_text('utf8'))['images']
    images = {name: asset(name, specs[name], download) for name in
              ('Ember.png', 'ThemeBanners.png', 'Lanterns.gif', 'Lanterns-Wallpaper.gif')}
    root = ET.Element('roblox', version='4')
    workspace = item(root, 'Workspace', 'Workspace')
    spawn = item(workspace, 'SpawnLocation', 'Spawn').find('Properties')
    ET.SubElement(spawn, 'bool', name='Anchored').text = 'true'
    ET.SubElement(spawn, 'int', name='Duration').text = '0'
    size = ET.SubElement(spawn, 'Vector3', name='size')
    for axis, val in zip('XYZ', ('96', '1', '96')):
        ET.SubElement(size, axis).text = val
    http = item(root, 'HttpService', 'HttpService')
    ET.SubElement(http.find('Properties'), 'bool', name='HttpEnabled').text = 'false'
    storage = item(root, 'ReplicatedStorage', 'ReplicatedStorage')
    item(storage, 'ModuleScript', 'Arod', source='Arod.luau')
    item(storage, 'ModuleScript', 'ReopenGif', source='editor/ReopenGif.luau')
    item(storage, 'ModuleScript', 'StudioTests', source='tests/StudioTests.luau')
    server = item(root, 'ServerScriptService', 'ServerScriptService')
    item(server, 'Script', 'ArodGifFetch', source='editor/ReopenGif.server.luau')
    item(server, 'Script', 'FriendAccountAge', source='editor/FriendAccountAge.server.luau')
    starter = item(root, 'StarterGui', 'StarterGui')
    ET.SubElement(starter.find('Properties'), 'token', name='ScreenOrientation').text = '2'
    gui = item(starter, 'ScreenGui', 'ArodDemo')
    for tag, name, value in [('int', 'DisplayOrder', '50'), ('bool', 'ResetOnSpawn', 'false'),
                             ('token', 'ScreenInsets', '2'), ('token', 'ZIndexBehavior', '0')]:
        ET.SubElement(gui.find('Properties'), tag, name=name).text = value
    demo = item(gui, 'LocalScript', 'ModernDemo', source='editor/ModernDemo.client.luau')
    item(demo, 'ModuleScript', 'Arod', ref='EditorArod', source='Arod.luau')
    item(demo, 'ModuleScript', 'KeyPrompt', source='editor/KeyPrompt.luau')
    appearance = item(demo, 'ModuleScript', 'Appearance', source='assets/settings/Appearance.luau')
    item(appearance, 'ModuleScript', 'ReopenMedia', source='assets/settings/ReopenMedia.luau')
    for name in ('Ember', 'ThemeBanners'):
        with Image.open(io.BytesIO(images[name + '.png'])) as image:
            item(appearance, 'StringValue', name, value=pack(image))
    item(appearance, 'StringValue', 'Lanterns', value=base64.b64encode(images['Lanterns.gif']).decode('ascii'))
    with Image.open(io.BytesIO(images['Lanterns-Wallpaper.gif'])) as image:
        movie = item(appearance, 'StringValue', 'GIF', value=f'{image.width}x{image.height}')
        for i, frame in enumerate(ImageSequence.Iterator(image)):
            item(movie, 'StringValue', f'GIF{i:03}', value=f"{frame.info['duration']}:{pack(frame)}")
    return ET.tostring(root, encoding='utf-8')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='New .rbxlx file; an existing file is never overwritten')
    parser.add_argument('--from-github', action='store_true', help='Fetch just the four images from GitHub')
    args = parser.parse_args()
    data = build(args.from_github)
    with args.output.open('xb') as file:
        file.write(data)
    print(f'Built {args.output} ({len(data):,} bytes)')
