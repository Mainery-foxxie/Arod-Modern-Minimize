import re
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


class SectionIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.library = (ROOT / 'Arod.luau').read_text(encoding='utf-8')
        cls.demo = (ROOT / 'editor' / 'ModernDemo.client.luau').read_text(encoding='utf-8')

    def test_sections_accept_each_control_and_keep_dropdown_list_inside(self):
        section = self.library.split('local function buildSection', 1)[1].split('Lib.UI =', 1)[0]
        self.assertIn('function section:AddControl(control)', section)
        self.assertIn('control.Row.Parent=rows', section)
        self.assertIn('if control.List then control.List.Parent=rows end', section)

    def test_main_demo_groups_controls_in_multiple_sections(self):
        start = self.demo.find("local general = main:Section('General')")
        self.assertGreaterEqual(start, 0, 'Main demo has no General section')
        main = self.demo[start:].split('local switch', 1)[0]
        self.assertGreaterEqual(len(re.findall(r'=\s*main:Section\(', main)), 2)
        for method in ('Slider', 'Dropdown', 'TextBox', 'Keybind'):
            self.assertRegex(main, rf'\w+:AddControl\(main:{method}\(')
        self.assertRegex(main, r'\w+:AddToggle\(')

    def test_content_change_retargets_an_active_section_tween(self):
        section = self.library.split('local function buildSection', 1)[1].split('Lib.UI =', 1)[0]
        self.assertIn('fit(resize~=nil)', section)


if __name__ == '__main__':
    unittest.main()
