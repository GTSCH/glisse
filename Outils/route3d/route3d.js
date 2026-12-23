// Glisse : la route de la pause, en 3D (three.js). Co-créé avec Claude Opus 5.5
//
// Une route sans fin au crépuscule, entre prés, forêts de sapins et de mélèzes,
// et de petits villages éclairés. La caméra suit la route ; on guide seulement
// à gauche et à droite. Sans guider, la voiture glisse doucement vers un bord.
//
// Ce fichier est regroupé avec three.js dans ../../Ressources/Pause/route3d.js
// par `node construire.mjs` (aucune ressource n'est chargée ailleurs).

import {
  WebGLRenderer, Scene, PerspectiveCamera, FogExp2, Color, Vector2, Vector3, Group, Mesh, InstancedMesh,
  BufferGeometry, BufferAttribute, Float32BufferAttribute, CylinderGeometry, ConeGeometry, BoxGeometry, PlaneGeometry,
  IcosahedronGeometry, MeshLambertMaterial, MeshStandardMaterial, MeshBasicMaterial, HemisphereLight, DirectionalLight,
  SpotLight, Object3D, DoubleSide, CanvasTexture, SRGBColorSpace, RepeatWrapping, BackSide, AdditiveBlending, NeutralToneMapping,
  PMREMGenerator, EquirectangularReflectionMapping, Sprite, SpriteMaterial, MathUtils, DynamicDrawUsage,
} from "three";
import { EffectComposer } from "three/addons/postprocessing/EffectComposer.js";
import { RenderPass } from "three/addons/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/addons/postprocessing/UnrealBloomPass.js";
import { OutputPass } from "three/addons/postprocessing/OutputPass.js";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";

// --- Bruit ---------------------------------------------------------------

function creerBruit(graine) {
  const p = new Uint8Array(512);
  let s = graine >>> 0 || 1;
  const alea = () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296);
  const perm = [...Array(256).keys()];
  for (let i = 255; i > 0; i--) { const j = Math.floor(alea() * (i + 1)); [perm[i], perm[j]] = [perm[j], perm[i]]; }
  for (let i = 0; i < 512; i++) p[i] = perm[i & 255];
  const grad = (h, x, y) => { const a = (h & 7) * 0.7853981634; return Math.cos(a) * x + Math.sin(a) * y; };
  const fade = (t) => t * t * t * (t * (t * 6 - 15) + 10);
  const bruit = (x, y) => {
    const X = Math.floor(x), Y = Math.floor(y), xf = x - X, yf = y - Y, xi = X & 255, yi = Y & 255;
    const u = fade(xf), v = fade(yf);
    const aa = p[p[xi] + yi], ab = p[p[xi] + yi + 1], ba = p[p[xi + 1] + yi], bb = p[p[xi + 1] + yi + 1];
    const x1 = grad(aa, xf, yf) + (grad(ba, xf - 1, yf) - grad(aa, xf, yf)) * u;
    const x2 = grad(ab, xf, yf - 1) + (grad(bb, xf - 1, yf - 1) - grad(ab, xf, yf - 1)) * u;
    return (x1 + (x2 - x1) * v) * 1.4;
  };
  const fbm = (x, y, o = 4) => { let t = 0, a = 0.5, f = 1, n = 0; for (let i = 0; i < o; i++) { t += a * bruit(x * f, y * f); n += a; a *= 0.5; f *= 2.03; } return t / n; };
  return { bruit, fbm, alea };
}

const lisse = (a, b, x) => { const t = MathUtils.clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

// --- Textures dessinées ----------------------------------------------------

function textureRoute() {
  const c = document.createElement("canvas");
  c.width = 256; c.height = 1024;
  const x = c.getContext("2d");
  x.fillStyle = "#30323a"; x.fillRect(0, 0, 256, 1024);
  for (let i = 0; i < 9000; i++) {
    const v = Math.random();
    x.fillStyle = v < 0.5 ? `rgba(20,22,28,${Math.random() * 0.25})` : `rgba(150,150,160,${Math.random() * 0.12})`;
    x.fillRect(Math.random() * 256, Math.random() * 1024, 1 + Math.random() * 2, 1 + Math.random() * 2);
  }
  // Traces des roues, un peu plus lisses et plus sombres.
  for (const cx of [0.17, 0.33, 0.67, 0.83]) {
    const g = x.createLinearGradient((cx - 0.06) * 256, 0, (cx + 0.06) * 256, 0);
    g.addColorStop(0, "rgba(20,20,26,0)"); g.addColorStop(0.5, "rgba(20,20,26,0.18)"); g.addColorStop(1, "rgba(20,20,26,0)");
    x.fillStyle = g; x.fillRect((cx - 0.06) * 256, 0, 0.12 * 256, 1024);
  }
  x.fillStyle = "#c9c5bb";
  x.fillRect(256 * 0.025, 0, 256 * 0.018, 1024);
  x.fillRect(256 * (1 - 0.043), 0, 256 * 0.018, 1024);
  x.fillRect(256 * 0.4915, 0, 256 * 0.017, 1024 * 0.33);
  const t = new CanvasTexture(c);
  t.wrapS = RepeatWrapping; t.wrapT = RepeatWrapping;
  t.colorSpace = SRGBColorSpace;
  return t;
}

function textureDouce(r, g, b) {
  const c = document.createElement("canvas");
  c.width = c.height = 128;
  const x = c.getContext("2d");
  const gr = x.createRadialGradient(64, 64, 0, 64, 64, 64);
  gr.addColorStop(0, `rgba(${r},${g},${b},1)`); gr.addColorStop(0.4, `rgba(${r},${g},${b},0.45)`); gr.addColorStop(1, `rgba(${r},${g},${b},0)`);
  x.fillStyle = gr; x.fillRect(0, 0, 128, 128);
  const t = new CanvasTexture(c);
  t.colorSpace = SRGBColorSpace;
  return t;
}

// --- Géométries -----------------------------------------------------------

function geometrieSapin() {
  const parts = [];
  const tronc = new CylinderGeometry(0.035, 0.05, 0.16, 5);
  tronc.translate(0, 0.08, 0);
  parts.push(tronc);
  const etages = [[0.34, 0.42, 0.12], [0.28, 0.36, 0.3], [0.21, 0.32, 0.48], [0.14, 0.28, 0.66], [0.07, 0.2, 0.84]];
  for (const [r, h, y] of etages) {
    const c = new ConeGeometry(r, h, 7, 1);
    c.translate(0, y + h / 2 - 0.04, 0);
    parts.push(c);
  }
  return mergeGeometries(parts.map((g) => (g.index ? g.toNonIndexed() : g)));
}

function geometrieFeuillu() {
  const tronc = new CylinderGeometry(0.04, 0.06, 0.4, 5);
  tronc.translate(0, 0.2, 0);
  const a = new IcosahedronGeometry(0.34, 0); a.translate(0, 0.62, 0);
  const b = new IcosahedronGeometry(0.24, 0); b.translate(0.16, 0.8, 0.05);
  const c = new IcosahedronGeometry(0.22, 0); c.translate(-0.15, 0.76, -0.06);
  return mergeGeometries([tronc, a, b, c].map((g) => (g.index ? g.toNonIndexed() : g)));
}

function geometrieMaison() {
  // Un chalet : un bloc et un toit à deux pans, de 1 × 1 × 1 avant mise à l'échelle.
  const murs = new BoxGeometry(1, 0.62, 1);
  murs.translate(0, 0.31, 0);
  const toit = new BufferGeometry();
  const h = 0.62, f = 1.12, l = 0.62, k = 0.42;
  const v = [
    -l, h, -f / 2, l, h, -f / 2, 0, h + k, -f / 2,
    l, h, f / 2, -l, h, f / 2, 0, h + k, f / 2,
    -l, h, -f / 2, 0, h + k, -f / 2, 0, h + k, f / 2, -l, h, -f / 2, 0, h + k, f / 2, -l, h, f / 2,
    l, h, -f / 2, l, h, f / 2, 0, h + k, f / 2, l, h, -f / 2, 0, h + k, f / 2, 0, h + k, -f / 2,
  ];
  toit.setAttribute("position", new Float32BufferAttribute(v, 3));
  toit.computeVertexNormals();
  return { murs: murs.toNonIndexed(), toit };
}

// --- La scène ----------------------------------------------------------------

export function creer(canvas, options = {}) {
  const images = options.images || {};
  const graine = (Math.random() * 1e9) | 0;
  const N = creerBruit(graine);
  const P = [N.alea() * 6.28, N.alea() * 6.28, N.alea() * 6.28, N.alea() * 6.28, N.alea() * 6.28, N.alea() * 6.28];

  const renderer = new WebGLRenderer({ canvas, antialias: true, powerPreference: "high-performance" });
  renderer.toneMapping = NeutralToneMapping;
  renderer.toneMappingExposure = 1.0;

  const brume = new Color().setRGB(158 / 255, 152 / 255, 180 / 255, SRGBColorSpace);
  const scene = new Scene();
  scene.background = brume.clone();
  scene.fog = new FogExp2(brume.clone(), 0.0021);

  const camera = new PerspectiveCamera(58, 1, 0.1, 6000);
  camera.rotation.order = "YXZ";

  // Le ciel : la photo du crépuscule, doublée de son reflet pour faire le tour.
  let ciel = null, cielH = 1, horizonCiel = 0.735;
  const RAYON = 2400;
  if (images.ciel) {
    // Au-dessus de la photo, le ciel continue en dégradé jusqu'au bleu de la nuit.
    const im = images.ciel, c = document.createElement("canvas"), haut = Math.round(im.height * 0.8);
    c.width = im.width * 2; c.height = im.height + haut;
    const x = c.getContext("2d");
    x.drawImage(im, 0, haut);
    x.save(); x.translate(c.width, 0); x.scale(-1, 1); x.drawImage(im, 0, haut); x.restore();
    const ech = document.createElement("canvas"); ech.width = 32; ech.height = 4;
    const xe0 = ech.getContext("2d"); xe0.drawImage(im, 0, 0, im.width, 6, 0, 0, 32, 4);
    const d0 = xe0.getImageData(0, 0, 32, 4).data;
    let r0 = 0, g0 = 0, b0 = 0;
    for (let i = 0; i < d0.length; i += 4) { r0 += d0[i]; g0 += d0[i + 1]; b0 += d0[i + 2]; }
    const nn = d0.length / 4; r0 /= nn; g0 /= nn; b0 /= nn;
    const gr = x.createLinearGradient(0, 0, 0, haut + 2);
    gr.addColorStop(0, `rgb(${r0 * 0.42 | 0},${g0 * 0.42 | 0},${b0 * 0.55 | 0})`);
    gr.addColorStop(1, `rgb(${r0 | 0},${g0 | 0},${b0 | 0})`);
    x.fillStyle = gr; x.fillRect(0, 0, c.width, haut + 2);
    // Quelques étoiles dans le haut du ciel.
    for (let i = 0; i < 260; i++) {
      const sx = Math.random() * c.width, sy = Math.random() * haut * 0.85;
      x.fillStyle = `rgba(255,250,240,${(0.25 + Math.random() * 0.6) * (1 - sy / haut)})`;
      x.fillRect(sx, sy, Math.random() < 0.15 ? 2 : 1, Math.random() < 0.15 ? 2 : 1);
    }
    const t = new CanvasTexture(c);
    t.colorSpace = SRGBColorSpace; t.wrapS = RepeatWrapping;
    // Le panorama fait quatre fois le tour : vue de face, chaque image occupe à peu près le champ de vision.
    t.repeat.set(-2, 1); t.offset.set(1, 0);
    cielH = (2 * Math.PI * RAYON * c.height) / (2 * c.width);
    horizonCiel = (haut + im.height * 0.735) / c.height;
    const g = new CylinderGeometry(RAYON, RAYON, cielH, 96, 1, true);
    ciel = new Mesh(g, new MeshBasicMaterial({ map: t, side: BackSide, fog: false, depthWrite: false, toneMapped: false }));
    ciel.renderOrder = -1;
    scene.add(ciel);
    // Un reflet du ciel pour l'asphalte et les surfaces lisses.
    const eq = document.createElement("canvas");
    eq.width = 1024; eq.height = 512;
    const xe = eq.getContext("2d");
    xe.fillStyle = "#2a2a48"; xe.fillRect(0, 0, 1024, 512);
    xe.drawImage(c, 0, 0, c.width, c.height * 0.92, 0, 0, 1024, 512 * 0.5);
    xe.fillStyle = `rgb(${158},${152},${180})`; xe.fillRect(0, 512 * 0.52, 1024, 512 * 0.48);
    const te = new CanvasTexture(eq);
    te.mapping = EquirectangularReflectionMapping; te.colorSpace = SRGBColorSpace;
    const pm = new PMREMGenerator(renderer);
    scene.environment = pm.fromEquirectangular(te).texture;
    scene.environmentIntensity = 0.38;
    pm.dispose(); te.dispose();
  }

  // Lumières du crépuscule.
  const hemi = new HemisphereLight(0xd9b8e6, 0x2c2838, 1.5);
  scene.add(hemi);
  const soleil = new DirectionalLight(0xffb48c, 1.1);
  soleil.position.set(-0.55, 0.12, -1).multiplyScalar(100);
  scene.add(soleil);
  scene.add(soleil.target);
  const phares = new SpotLight(0xfff0d8, 240, 130, 0.42, 0.85, 1.6);
  scene.add(phares);
  scene.add(phares.target);

  // Matériaux partagés.
  const texRoute = textureRoute();
  texRoute.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
  // Un asphalte mat : le ciel et le soleil ne s'y reflètent presque plus.
  const matRoute = new MeshStandardMaterial({ map: texRoute, roughness: 0.92, metalness: 0.0, envMapIntensity: 0.4 });
  const matBas = new MeshLambertMaterial({ vertexColors: true });
  const matSol = new MeshLambertMaterial({ vertexColors: true });
  const matSapin = new MeshLambertMaterial({ flatShading: true });
  const matFeuillu = new MeshLambertMaterial({ flatShading: true });
  const matPoteau = new MeshLambertMaterial({ color: 0xd8d8d2 });
  const matCatadioptre = new MeshBasicMaterial({ toneMapped: true });
  const matMurs = new MeshLambertMaterial({ color: 0x6b5a4c });
  const matToit = new MeshLambertMaterial({ color: 0x2e2c33, flatShading: true, side: DoubleSide });
  const matFenetre = new MeshBasicMaterial({ color: new Color(3.2, 2.0, 0.9), fog: true });
  const matAmpoule = new MeshBasicMaterial({ color: new Color(6, 4.2, 2.2) });
  const matMat = new MeshLambertMaterial({ color: 0x2b2b30 });
  const matFlaque = new MeshBasicMaterial({ map: textureDouce(255, 196, 120), transparent: true, blending: AdditiveBlending, depthWrite: false, opacity: 0.18, polygonOffset: true, polygonOffsetFactor: -4 });
  const matHalo = new SpriteMaterial({ map: textureDouce(255, 205, 140), blending: AdditiveBlending, depthWrite: false, transparent: true, opacity: 0.3 });
  const matBrume = new SpriteMaterial({ map: textureDouce(225, 216, 236), transparent: true, depthWrite: false, opacity: 0.32 });

  const geoSapin = geometrieSapin(), geoFeuillu = geometrieFeuillu(), geoMaison = geometrieMaison();
  const geoPoteau = new BoxGeometry(0.11, 0.95, 0.11); geoPoteau.translate(0, 0.475, 0);
  const geoCata = new BoxGeometry(0.06, 0.16, 0.125); geoCata.translate(0, 0.78, 0);
  const geoMat = new CylinderGeometry(0.07, 0.09, 6.2, 6); geoMat.translate(0, 3.1, 0);
  const geoBras = new BoxGeometry(1.4, 0.08, 0.08); geoBras.translate(-0.65, 6.15, 0);
  const geoTete = new BoxGeometry(0.5, 0.12, 0.25); geoTete.translate(-1.3, 6.1, 0);
  const geoAmpoule = new BoxGeometry(0.36, 0.05, 0.16); geoAmpoule.translate(-1.3, 6.03, 0);
  const geoFenetre = new PlaneGeometry(1, 1);

  // --- Le tracé de la route ---

  const DS = 2, CHUNK = 60, DEVANT = 8, DERRIERE = 1;
  const DEMI = 3.6, BAS = 1.1;
  const COLS = [4.7, 5.6, 7, 9.2, 12.5, 17, 23, 31, 42, 56, 74, 98, 128, 165, 210];
  const pts = [];
  let OX = 0, OZ = 0;

  const courbure = (s) => 0.00145 * Math.sin(s / 430 + P[0]) + 0.0009 * Math.sin(s / 241 + P[1]) + 0.0005 * Math.sin(s / 977 + P[2]);
  const altitude = (s) => 6.5 * Math.sin(s / 650 + P[3]) + 3.2 * Math.sin(s / 297 + P[4]) + 1.2 * Math.sin(s / 151 + P[5]);
  const VILLAGE = 2600;
  const village = (s) => { const m = ((s % VILLAGE) + VILLAGE) % VILLAGE; return s > 400 && m > 1500 && m < 1900; };

  function point(i) {
    while (pts.length <= i) {
      const n = pts.length;
      if (n === 0) { pts.push({ x: 0, y: altitude(0), z: 0, h: 0 }); continue; }
      const p = pts[n - 1], s = n * DS, h = p.h + courbure(s) * DS;
      pts.push({ x: p.x + Math.sin(h) * DS, y: altitude(s), z: p.z - Math.cos(h) * DS, h });
    }
    return pts[i];
  }

  function surRoute(s) {
    const f = s / DS, i = Math.floor(f), k = f - i;
    const a = point(i), b = point(i + 1);
    const h = a.h + (b.h - a.h) * k;
    return { x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k, z: a.z + (b.z - a.z) * k, h, rx: Math.cos(h), rz: Math.sin(h) };
  }

  function sol(i, d) {
    const p = point(i), ad = Math.abs(d), rx = Math.cos(p.h), rz = Math.sin(p.h);
    const wx = p.x + rx * d + OX, wz = p.z + rz * d + OZ;
    let h = p.y - 0.1;
    if (ad > DEMI + BAS) {
      const t = lisse(6, 70, ad);
      const fosse = -0.55 * Math.exp(-(((ad - 6.6) / 1.4) ** 2));
      const relief = N.fbm(wx / 240, wz / 240, 4) * 34 + N.fbm(wx / 60, wz / 60, 2) * 4;
      const crete = (ad / 200) ** 2 * 50 * (0.65 + 0.35 * N.fbm(wx / 600 + 9, wz / 600, 2));
      h += fosse + t * relief + crete;
    }
    return { h, wx, wz, x: p.x + rx * d, z: p.z + rz * d };
  }

  // --- Les tronçons : route, accotements, terrain, arbres, villages ---

  const troncons = new Map();
  const tmp = new Object3D();
  const couleur = new Color();

  function couleurSol(wx, wz, h, ad, foret) {
    const n = N.fbm(wx / 90, wz / 90, 2) * 0.5 + 0.5;
    // Prés bleutés au crépuscule, sous-bois plus sombres, quelques champs plus chauds.
    const pre = [0.2 + n * 0.05, 0.25 + n * 0.05, 0.27 + n * 0.03];
    const bois = [0.1, 0.13, 0.15];
    const chaud = N.fbm(wx / 400 + 3, wz / 400, 2) > 0.25 ? 1 : 0;
    const k = MathUtils.clamp(foret * 1.6, 0, 1);
    let r = pre[0] * (1 - k) + bois[0] * k, g = pre[1] * (1 - k) + bois[1] * k, b = pre[2] * (1 - k) + bois[2] * k;
    if (chaud && k < 0.5) { r += 0.06; g += 0.03; }
    if (ad < 7.5) { r *= 0.85; g *= 0.85; b *= 0.85; }
    return couleur.setRGB(r, g, b, SRGBColorSpace);
  }

  const foret = (wx, wz) => lisse(-0.08, 0.22, N.fbm(wx / 320 + 40, wz / 320, 3));

  function creerTroncon(c) {
    const i0 = c * CHUNK, i1 = i0 + CHUNK;
    point(i1 + 1);
    const o = point(i0);
    const groupe = new Group();
    groupe.position.set(o.x, 0, o.z);
    const geos = [];

    // La route et ses accotements.
    {
      const lignes = [-DEMI - BAS, -DEMI, DEMI, DEMI + BAS];
      const pos = [], uv = [], pos2 = [], col2 = [];
      for (let i = i0; i <= i1; i++) {
        const p = point(i), rx = Math.cos(p.h), rz = Math.sin(p.h), s = i * DS;
        for (let k = 1; k <= 2; k++) {
          const d = lignes[k];
          pos.push(p.x + rx * d - o.x, p.y, p.z + rz * d - o.z);
          uv.push(k === 1 ? 0 : 1, s / 12);
        }
        for (const d of lignes) {
          const y = Math.abs(d) > DEMI + 0.5 ? p.y - 0.06 : p.y - 0.01;
          pos2.push(p.x + rx * d - o.x, y, p.z + rz * d - o.z);
          col2.push(0.2, 0.2, 0.22);
        }
      }
      const idx = [], idx2 = [];
      for (let r = 0; r < CHUNK; r++) {
        const a = r * 2, b = a + 2;
        idx.push(a, a + 1, b, a + 1, b + 1, b);
        for (const k of [0, 2]) { const a2 = r * 4 + k, b2 = a2 + 4; idx2.push(a2, a2 + 1, b2, a2 + 1, b2 + 1, b2); }
      }
      const g = new BufferGeometry();
      g.setAttribute("position", new Float32BufferAttribute(pos, 3));
      g.setAttribute("uv", new Float32BufferAttribute(uv, 2));
      g.setIndex(idx); g.computeVertexNormals();
      groupe.add(new Mesh(g, matRoute)); geos.push(g);
      const g2 = new BufferGeometry();
      g2.setAttribute("position", new Float32BufferAttribute(pos2, 3));
      g2.setAttribute("color", new Float32BufferAttribute(col2, 3));
      g2.setIndex(idx2); g2.computeVertexNormals();
      groupe.add(new Mesh(g2, matBas)); geos.push(g2);
    }

    // Le terrain, de part et d'autre.
    for (const cote of [-1, 1]) {
      const pos = [], col = [], cols = COLS.map((d) => d * cote);
      for (let i = i0; i <= i1; i++) {
        for (const d of cols) {
          const t = sol(i, d);
          pos.push(t.x - o.x, t.h, t.z - o.z);
          const c2 = couleurSol(t.wx, t.wz, t.h, Math.abs(d), foret(t.wx, t.wz));
          col.push(c2.r, c2.g, c2.b);
        }
      }
      const nc = cols.length, idx = [];
      for (let r = 0; r < CHUNK; r++) {
        for (let k = 0; k < nc - 1; k++) {
          const a = r * nc + k, b = a + nc;
          if (cote > 0) idx.push(a, a + 1, b, a + 1, b + 1, b);
          else idx.push(a, b, a + 1, a + 1, b, b + 1);
        }
      }
      const g = new BufferGeometry();
      g.setAttribute("position", new Float32BufferAttribute(pos, 3));
      g.setAttribute("color", new Float32BufferAttribute(col, 3));
      g.setIndex(idx); g.computeVertexNormals();
      groupe.add(new Mesh(g, matSol)); geos.push(g);
    }

    // Les arbres.
    const sapins = [], feuillus = [];
    const essais = 300;
    for (let n = 0; n < essais; n++) {
      const i = i0 + Math.floor(N.alea() * CHUNK), cote = N.alea() < 0.5 ? -1 : 1;
      const d = cote * (9 + Math.pow(N.alea(), 1.5) * 190);
      const t = sol(i, d);
      const s = i * DS;
      let dens = 0.06 + foret(t.wx, t.wz) * 0.9;
      if (village(s) && Math.abs(d) < 60) dens *= 0.15;
      if (N.alea() > dens) continue;
      const echelle = 7 + N.alea() * 11;
      const r = N.alea();
      const liste = r < 0.82 || Math.abs(d) < 35 ? sapins : feuillus;
      liste.push({ x: t.x - o.x, y: t.h - 0.2, z: t.z - o.z, e: echelle * (liste === feuillus ? 0.85 : 1), m: r < 0.6 ? 0 : r < 0.82 ? 1 : 2 });
    }
    const instancier = (liste, geo, mat, teinte) => {
      if (!liste.length) return;
      const im = new InstancedMesh(geo, mat, liste.length);
      liste.forEach((a, k) => {
        tmp.position.set(a.x, a.y, a.z);
        tmp.rotation.set(0, N.alea() * 6.28, 0);
        tmp.scale.set(a.e * (0.8 + N.alea() * 0.3), a.e, a.e * (0.8 + N.alea() * 0.3));
        tmp.updateMatrix();
        im.setMatrixAt(k, tmp.matrix);
        im.setColorAt(k, teinte(a));
      });
      groupe.add(im);
    };
    // Sapins sombres, mélèzes dorés, et quelques feuillus roux.
    instancier(sapins, geoSapin, matSapin, (a) => {
      const v = N.alea() * 0.04;
      return a.m === 0 ? couleur.setRGB(0.06 + v, 0.09 + v, 0.1 + v, SRGBColorSpace) : couleur.setRGB(0.33 + v * 2, 0.24 + v, 0.12, SRGBColorSpace);
    });
    instancier(feuillus, geoFeuillu, matFeuillu, () => {
      const v = N.alea();
      return v < 0.5 ? couleur.setRGB(0.38, 0.19, 0.09, SRGBColorSpace) : couleur.setRGB(0.36, 0.27, 0.11, SRGBColorSpace);
    });

    // Les balises au bord de la route, tous les 50 mètres.
    const balises = [];
    for (let i = i0; i < i1; i++) if ((i * DS) % 50 === 0) for (const cote of [-1, 1]) balises.push({ i, cote });
    if (balises.length) {
      const imP = new InstancedMesh(geoPoteau, matPoteau, balises.length);
      const imC = new InstancedMesh(geoCata, matCatadioptre, balises.length);
      imC.instanceMatrix.setUsage(DynamicDrawUsage);
      balises.forEach((b, k) => {
        const p = point(b.i), d = b.cote * (DEMI + BAS + 0.35);
        tmp.position.set(p.x + Math.cos(p.h) * d - o.x, p.y - 0.05, p.z + Math.sin(p.h) * d - o.z);
        tmp.rotation.set(0, -p.h, 0); tmp.scale.set(1, 1, 1); tmp.updateMatrix();
        imP.setMatrixAt(k, tmp.matrix);
        imC.setMatrixAt(k, tmp.matrix);
        imC.setColorAt(k, couleur.setRGB(0.2, 0.15, 0.1));
        b.monde = new Vector3(tmp.position.x + o.x, p.y + 0.7, tmp.position.z + o.z);
        b.base = b.cote < 0 ? [1.0, 0.55, 0.12] : [1.0, 0.95, 0.88];
      });
      groupe.add(imP); groupe.add(imC);
      groupe.userData.balises = balises; groupe.userData.cata = imC;
    }

    // Un village : des chalets aux fenêtres éclairées, des réverbères.
    const s0 = i0 * DS;
    if (village(s0) || village(s0 + CHUNK * DS)) {
      for (let i = i0; i < i1; i += 2) {
        const s = i * DS;
        if (!village(s)) continue;
        const p = point(i), rx = Math.cos(p.h), rz = Math.sin(p.h);
        if (s % 36 === 0) {
          // Réverbère à droite, avec sa flaque de lumière sur la route.
          const d = DEMI + BAS + 0.6;
          const lx = p.x + rx * d - o.x, lz = p.z + rz * d - o.z;
          const lamp = new Group();
          lamp.position.set(lx, p.y - 0.05, lz);
          lamp.rotation.y = -p.h;
          lamp.add(new Mesh(geoMat, matMat), new Mesh(geoBras, matMat), new Mesh(geoTete, matMat), new Mesh(geoAmpoule, matAmpoule));
          groupe.add(lamp);
          const halo = new Sprite(matHalo);
          halo.position.set(lx - rx * 1.3, p.y + 5.9, lz - rz * 1.3);
          halo.scale.set(4.5, 4.5, 1);
          groupe.add(halo);
          const flaque = new Mesh(new PlaneGeometry(13, 13), matFlaque);
          flaque.rotation.set(-Math.PI / 2, 0, -p.h);
          flaque.position.set(lx - rx * 3.2, p.y + 0.02, lz - rz * 3.2);
          groupe.add(flaque); geos.push(flaque.geometry);
        }
        if (N.alea() < 0.42) {
          const cote = N.alea() < 0.5 ? -1 : 1, d = cote * (13 + N.alea() * 26);
          const t = sol(i, d);
          const L = 8 + N.alea() * 5, Hm = 7 + N.alea() * 3, Pm = 9 + N.alea() * 4;
          const maison = new Group();
          maison.position.set(t.x - o.x, Math.min(t.h, p.y + 1.5) - 0.3, t.z - o.z);
          maison.rotation.y = -p.h + (N.alea() - 0.5) * 0.3;
          const m1 = new Mesh(geoMaison.murs, matMurs); m1.scale.set(L, Hm, Pm);
          const m2 = new Mesh(geoMaison.toit, matToit); m2.scale.set(L, Hm, Pm);
          maison.add(m1, m2);
          // Fenêtres sur la façade qui regarde la route.
          const face = -cote;
          for (let f = 0; f < 4; f++) {
            if (N.alea() < 0.35) continue;
            const w = new Mesh(geoFenetre, matFenetre);
            w.scale.set(1.0, 1.25, 1);
            w.position.set(face * (L / 2 + 0.02), Hm * (f < 2 ? 0.2 : 0.47), (f % 2 ? 1 : -1) * Pm * 0.22);
            w.rotation.y = face * Math.PI / 2;
            maison.add(w);
          }
          groupe.add(maison);
        }
      }
    }

    // Des nappes de brume posées dans les creux.
    for (let n = 0; n < 3; n++) {
      const i = i0 + Math.floor(N.alea() * CHUNK), d = (N.alea() < 0.5 ? -1 : 1) * (80 + N.alea() * 110);
      const t = sol(i, d);
      const sp = new Sprite(matBrume);
      const e = 50 + N.alea() * 70;
      // Posée assez haut pour que le sol ne la coupe pas d'un trait net.
      sp.position.set(t.x - o.x, t.h + e * 0.24 + 3, t.z - o.z);
      sp.scale.set(e * 2.2, e * 0.45, 1);
      groupe.add(sp);
    }

    scene.add(groupe);
    troncons.set(c, { groupe, geos });
  }

  function supprimerTroncon(c) {
    const t = troncons.get(c);
    if (!t) return;
    scene.remove(t.groupe);
    for (const g of t.geos) g.dispose();
    t.groupe.traverse((o) => { if (o.isInstancedMesh) o.dispose(); });
    troncons.delete(c);
  }

  // Quand on s'éloigne trop de l'origine, on y ramène tout, pour garder la précision.
  function recentrer() {
    const p = surRoute(s), dx = p.x, dz = p.z;
    if (Math.hypot(dx, dz) < 4000) return;
    OX += dx; OZ += dz;
    for (const q of pts) { q.x -= dx; q.z -= dz; }
    for (const t of troncons.values()) {
      t.groupe.position.x -= dx; t.groupe.position.z -= dz;
      const b = t.groupe.userData.balises;
      if (b) for (const x of b) { x.monde.x -= dx; x.monde.z -= dz; }
    }
  }

  // --- Rendu ---

  const composer = new EffectComposer(renderer);
  composer.addPass(new RenderPass(scene, camera));
  const bloom = new UnrealBloomPass(new Vector2(256, 256), 0.3, 0.5, 0.97);
  composer.addPass(bloom);
  composer.addPass(new OutputPass());

  function redimensionner(w, h, dpr) {
    const q = Math.min(dpr, 1.5);
    renderer.setPixelRatio(q);
    renderer.setSize(w, h, false);
    composer.setPixelRatio(q);
    composer.setSize(w, h);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
  }

  // --- Conduite ---

  let s = 40, lat = 1.75, vLat = 0, vitesse = 15, lacet = 0;
  const VMAX = 2.8, BORD = 3.3;

  function image(dt, volant) {
    s += vitesse * dt;
    const k = courbure(s);
    // Dans un virage, la voiture glisse doucement vers l'extérieur si l'on ne guide pas.
    vLat = volant * 2.6 - k * vitesse * 26;
    lat += vLat * dt;
    let bord = 0;
    if (Math.abs(lat) > VMAX) {
      bord = MathUtils.clamp((Math.abs(lat) - VMAX) / (BORD - VMAX), 0, 1);
      lat = Math.sign(lat) * Math.min(Math.abs(lat), BORD);
    }
    const c = Math.floor(s / (CHUNK * DS));
    for (const k2 of [...troncons.keys()]) if (k2 < c - DERRIERE || k2 > c + DEVANT) supprimerTroncon(k2);
    // Un tronçon par image au plus, en commençant par le plus proche.
    for (let k2 = c - DERRIERE; k2 <= c + DEVANT; k2++) if (k2 >= 0 && !troncons.has(k2)) { creerTroncon(k2); break; }
    recentrer();

    const p = surRoute(s), loin = surRoute(s + 26);
    const ex = p.x + p.rx * lat, ez = p.z + p.rz * lat;
    const tx = loin.x + loin.rx * lat * 0.8, tz = loin.z + loin.rz * lat * 0.8;
    const cap = Math.atan2(tx - ex, -(tz - ez));
    lacet += (Math.atan2(vLat, vitesse) * 0.9 - lacet) * Math.min(1, dt * 4);
    const secousse = bord > 0 ? (Math.random() - 0.5) * 0.018 * bord : 0;
    camera.position.set(ex, p.y + 1.25 + secousse, ez);
    camera.rotation.set(Math.atan2(loin.y - p.y, 26) * 0.6 - 0.045, -(cap + lacet), -volant * 0.012);
    phares.position.copy(camera.position);
    phares.position.y -= 0.5;
    phares.target.position.set(ex + Math.sin(cap + lacet) * 30, p.y, ez - Math.cos(cap + lacet) * 30);
    soleil.target.position.copy(camera.position);
    soleil.position.copy(camera.position).add(new Vector3(-55, 12, -100));
    if (ciel) ciel.position.set(camera.position.x, camera.position.y + cielH * (horizonCiel - 0.5), camera.position.z);

    // Les catadioptres s'allument dans la lumière des phares.
    for (const t of troncons.values()) {
      const b = t.groupe.userData.balises;
      if (!b) continue;
      const im = t.groupe.userData.cata;
      for (let k3 = 0; k3 < b.length; k3++) {
        const d = camera.position.distanceTo(b[k3].monde);
        const e = 0.15 + 0.55 * Math.exp(-d / 40);
        im.setColorAt(k3, couleur.setRGB(b[k3].base[0] * e, b[k3].base[1] * e, b[k3].base[2] * e));
      }
      im.instanceColor.needsUpdate = true;
    }

    composer.render(dt);
    return { lat, bord, s };
  }

  return {
    image, redimensionner,
    allerA(z) { s = z; for (const k2 of [...troncons.keys()]) supprimerTroncon(k2); },
    preparerTout() { const c = Math.floor(s / (CHUNK * DS)); for (let k2 = Math.max(0, c - DERRIERE); k2 <= c + DEVANT; k2++) if (!troncons.has(k2)) creerTroncon(k2); },
    get lat() { return lat; },
  };
}
