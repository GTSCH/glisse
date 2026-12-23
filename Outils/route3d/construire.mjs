// Glisse : regroupe la route 3D et three.js en un seul fichier pour la pause.
// Co-créé avec Claude Opus 5.5
//
// Dans ce dossier : npm install, puis node construire.mjs.
// Le résultat remplace ../../Ressources/Pause/route3d.js.
import { build } from "esbuild";
import { fileURLToPath } from "node:url";
import path from "node:path";

const ici = path.dirname(fileURLToPath(import.meta.url));
await build({
  entryPoints: [path.join(ici, "route3d.js")], bundle: true, minify: true, format: "iife", globalName: "Route3D",
  target: ["safari15"], outfile: path.join(ici, "../../Ressources/Pause/route3d.js"), legalComments: "eof",
  banner: { js: "// Glisse : la route de la pause en 3D, avec three.js (licence MIT). Co-créé avec Claude Opus 5.5" },
});
console.log("route3d.js reconstruit");
