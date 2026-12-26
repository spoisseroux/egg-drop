"""Quick review montage per pal (PIL only): python artifacts/pals-2026-12-26/review.py [species...] -> review/<species>.png"""
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.join(HERE, "raw"); OUT = os.path.join(HERE, "review"); os.makedirs(OUT, exist_ok=True)
FR = ["turn-front", "turn-threeq", "turn-side", "turn-back", "turn-threeq-back", "neutral-threeq", "sunhat-front", "sunhat-threeq", "grown-front", "grown-back"]
for s in sys.argv[1:] or ["puppy", "kitten", "fox", "fawn", "axolotl", "dragon"]:
    K = 560; sheet = Image.new("RGB", (K * 5, K * 2), (241, 236, 230))
    for i, f in enumerate(FR):
        im = Image.open(os.path.join(RAW, "%s-%s.png" % (s, f))).convert("RGBA").resize((K, K), Image.LANCZOS)
        sheet.paste(im, ((i % 5) * K, (i // 5) * K), im)
    sheet.save(os.path.join(OUT, s + ".png"))
