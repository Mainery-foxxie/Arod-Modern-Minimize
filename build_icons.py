"""Build the two self-contained Luau modules into a fresh directory."""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / 'assets/icons'
BEGIN = '-- BEGIN bundled icons (build_icons.py)\n'
END = '-- END bundled icons\n'


def build():
    catalog = (SOURCE / 'Catalog.luau').read_text('utf8')
    source = (SOURCE / 'Icons.luau').read_text('utf8')
    library = (ROOT / 'Arod.luau').read_text('utf8')
    include = 'require(script.Parent.Catalog)'
    if source.count(include) != 1 or library.count(BEGIN) != 1 or library.count(END) != 1:
        raise ValueError('Check the catalog import and Arod icon bundle markers')
    icons = source.replace(include, f'(function()\n{catalog.rstrip()}\nend)()')
    start = library.index(BEGIN) + len(BEGIN)
    end = library.index(END, start)
    arod = library[:start] + f'Lib.Icons = (function()\n{icons.rstrip()}\nend)()\n' + library[end:]
    return {'Icons.luau': icons, 'Arod.luau': arod}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='Directory for new files; existing files are never overwritten')
    directory = parser.parse_args().output
    directory.mkdir(parents=True, exist_ok=True)
    for name, data in build().items():
        with (directory / name).open('xb') as dest:
            dest.write(data.encode('utf8'))
        print('Built', directory / name)
