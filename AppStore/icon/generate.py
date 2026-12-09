"""The app icon: Kvi's face on the qvevri (option 1 of the mascot canvas, approved 09.12.2026).

Renders the 1024 x 1024 icon with headless Chrome into Kartuli/Assets.xcassets/AppIcon.appiconset/AppIcon.png,
square and opaque (iOS rounds the corners itself). Usage: python3 AppStore/icon/generate.py
"""
import os, subprocess, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
JAR = "M46 14 L74 14 C74 26 98 38 98 66 C98 94 78 108 60 108 C42 108 22 94 22 66 C22 38 46 26 46 14 Z"
SVG = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120" width="1024" height="1024">
<defs><clipPath id="jar"><path d="{JAR}"/></clipPath></defs>
<rect width="120" height="120" fill="#15101A"/>
<circle cx="60" cy="64" r="50" fill="#2C2334" opacity="0.6"/>
<g transform="translate(6 4) scale(0.9)">
<g clip-path="url(#jar)"><rect width="120" height="120" fill="#B07A14"/><rect y="44" width="120" height="120" fill="#F0B23E"/></g>
<rect x="39" y="7" width="42" height="8" rx="4" fill="#F4EEF0"/>
<ellipse cx="47" cy="68" rx="5.4" ry="6.8" fill="#15101A"/><ellipse cx="73" cy="68" rx="5.4" ry="6.8" fill="#15101A"/>
<circle cx="48.8" cy="65.6" r="1.8" fill="#F4EEF0"/><circle cx="74.8" cy="65.6" r="1.8" fill="#F4EEF0"/>
<ellipse cx="37" cy="80" rx="6" ry="3.6" fill="#F0627E" opacity="0.6"/><ellipse cx="83" cy="80" rx="6" ry="3.6" fill="#F0627E" opacity="0.6"/>
<path d="M52 81 Q60 89 68 81" stroke="#15101A" stroke-width="3.4" fill="none" stroke-linecap="round"/>
</g></svg>'''

if __name__ == "__main__":
    out = os.path.join(ROOT, "Kartuli", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png")
    with tempfile.TemporaryDirectory() as tmp:
        page, shot = os.path.join(tmp, "icon.html"), os.path.join(tmp, "icon.png")
        with open(page, "w") as handle:
            handle.write(f'<!doctype html><style>*{{margin:0}}body{{width:1024px;height:1024px;overflow:hidden}}</style>{SVG}')
        subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                        "--force-device-scale-factor=1", "--window-size=1024,1024", f"--screenshot={shot}", f"file://{page}"],
                       capture_output=True, check=True)
        Image.open(shot).convert("RGB").crop((0, 0, 1024, 1024)).save(out)
    print(out)
