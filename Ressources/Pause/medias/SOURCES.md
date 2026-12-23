# Médias de la pause

Images générées en décembre 2026 pour Glisse, avec les modèles proposés par Recraft :

- `dehors.webp` (la ruelle d'un village valaisan sous la pluie, derrière la vitre), `mare.webp` (le fond de l'étang), `lin.webp` (la nappe du papier bulle), `table.webp` (la table de la boîte à formes) et `ciel.webp` (le ciel de la route) : modèle Nano Banana 3, agrandies avec l'outil d'agrandissement de Recraft.
- `hetre.webp` : le grain du bois de la boîte à formes et de ses pièces, même modèle.
- `koi-kohaku.webp`, `koi-ogon.webp`, `koi-showa.webp`, `nenuphar-*.webp`, `feuille-*.webp` et `pompe.webp` : même modèle, fond retiré avec Recraft, puis découpées. La pompe a été retournée et son tuyau d'origine effacé ; celui de la scène est dessiné.
- `mare.webp` : les feuilles qui figuraient au fond de l'eau ont été effacées (inpainting OpenCV) ; seules restent celles qui flottent.
- `bulle-pleine.webp` et `bulle-eclatee.webp` : six bulles pleines et six bulles éclatées, prises sur deux photos de papier bulle (même modèle) et converties en reflets et en ombres, pour se poser sur n'importe quel fond.
- `fenetre.webp` : la fenêtre vue de l'intérieur, même modèle ; ses vitres, générées d'un vert uni, ont été rendues transparentes.
- `jardin.webp` (le jardin du linge) et `pince.webp` (une pince à linge, fond retiré) : même modèle.
- `bureau.webp`, `bureau-fenetre.webp` (les bureaux du courrier et de la perforatrice) et `copieur.webp` (la photocopieuse) : même modèle, agrandies avec Recraft.
- `perfo.webp`, `perfo-levier.webp`, `classeur.webp`, `classeur-anneaux.webp`, `bac.webp`, `tampon.webp` et `enveloppe-*.webp` : même modèle, fond retiré avec Recraft. Le levier de la perforatrice et les anneaux du classeur ont été détourés à part pour être animés. Les adresses des enveloppes sont inventées.
- `pluie.mp3` : « Rain on Window », tiré du projet libre [Moodist](https://github.com/remvze/moodist), dont les sons sont sous licence CC0 ou Pixabay Content License. L'enregistrement a été recoupé pour boucler sans couture.
- `ronron.mp3` : « Cat Purring », du même projet Moodist et sous les mêmes licences. Une boucle d'une vingtaine de secondes a été découpée, filtrée et remise à niveau.

La fourrure du chat n'utilise aucune image : chaque poil et la robe sont dessinés par le code de la page.

La route en 3D utilise [three.js](https://threejs.org) (licence MIT), regroupé dans `../route3d.js`.

Après avoir changé une image ou le son, lancez `fabriquer-medias.py` pour mettre à jour `../medias.js`.

<sub>Co-créé avec Claude Opus 5.5</sub>
