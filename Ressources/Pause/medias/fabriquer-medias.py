#!/usr/bin/env python3
# Glisse : regroupe les images et le son de la pause dans ../medias.js.
# Co-créé avec Claude Opus 5.5
#
# La page de la pause lit ses médias depuis ce fichier, sous forme de données :
# une image chargée en fichier séparé ne pourrait pas servir de texture WebGL.
import base64, json, pathlib

ici = pathlib.Path(__file__).resolve().parent
donnees = {}
for f in sorted(ici.glob("*.webp")):
    donnees[f.stem] = "data:image/webp;base64," + base64.b64encode(f.read_bytes()).decode("ascii")
for son in ("pluie", "ronron"):
    donnees[son] = "data:audio/mpeg;base64," + base64.b64encode((ici / f"{son}.mp3").read_bytes()).decode("ascii")
sortie = ici.parent / "medias.js"
sortie.write_text("// Glisse : médias de la pause (généré par medias/fabriquer-medias.py). Co-créé avec Claude Opus 5.5\n"
                  "window.MEDIAS_BRUTS = " + json.dumps(donnees) + ";\n", encoding="utf-8")
print(f"{sortie.name} : {sortie.stat().st_size // 1024} Ko, {len(donnees)} médias")
