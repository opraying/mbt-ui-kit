// Writes UiKitIcons/id.mbt and UiKitIcons/lucide_paths.mbt from icons.json and
// the outlines of Lucide (ISC licence):
//   node scripts/icons/generate.mjs <path of the lucide-react package>
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const source = process.argv[2];
if (!source) {
  console.error("usage: node scripts/icons/generate.mjs <lucide-react>");
  process.exit(2);
}
const here = dirname(fileURLToPath(import.meta.url));
const out = join(here, "..", "..", "UiKitIcons");
const version = JSON.parse(readFileSync(join(source, "package.json"), "utf8")).version;
const groups = JSON.parse(readFileSync(join(here, "icons.json"), "utf8"));
const icons = Object.values(groups).flat();

const num = (v) => {
  const s = String(Math.round(v * 1000) / 1000);
  return s === "-0" ? "0.0" : s.includes(".") ? s : s + ".0";
};
const cmd = (name, ...v) => `${name}(${v.map(num).join(", ")})`;

// One arc as cubics, by the SVG implementation notes.
function arc(x1, y1, rx, ry, deg, large, sweep, x2, y2) {
  if (x1 === x2 && y1 === y2) return [];
  rx = Math.abs(rx);
  ry = Math.abs(ry);
  if (!rx || !ry) return [cmd("LineTo", x2, y2)];
  const p = (deg * Math.PI) / 180;
  const [c, s] = [Math.cos(p), Math.sin(p)];
  const [dx, dy] = [(x1 - x2) / 2, (y1 - y2) / 2];
  const [xp, yp] = [c * dx + s * dy, c * dy - s * dx];
  const over = Math.sqrt((xp * xp) / (rx * rx) + (yp * yp) / (ry * ry));
  if (over > 1) [rx, ry] = [rx * over, ry * over];
  const den = rx * rx * yp * yp + ry * ry * xp * xp;
  const k =
    (large === sweep ? -1 : 1) * Math.sqrt(Math.max(0, (rx * rx * ry * ry - den) / den));
  const [qx, qy] = [(k * rx * yp) / ry, (-k * ry * xp) / rx];
  const [cx, cy] = [c * qx - s * qy + (x1 + x2) / 2, s * qx + c * qy + (y1 + y2) / 2];
  const from = Math.atan2((yp - qy) / ry, (xp - qx) / rx);
  let turn = Math.atan2((-yp - qy) / ry, (-xp - qx) / rx) - from;
  if (sweep && turn < 0) turn += 2 * Math.PI;
  if (!sweep && turn > 0) turn -= 2 * Math.PI;
  const n = Math.max(1, Math.ceil(Math.abs(turn) / (Math.PI / 2) - 1e-6));
  const step = turn / n;
  const t = (4 / 3) * Math.tan(step / 4);
  const at = (a, b) => [cx + rx * a * c - ry * b * s, cy + rx * a * s + ry * b * c];
  const res = [];
  for (let i = 0; i < n; i++) {
    const [a, b] = [from + i * step, from + (i + 1) * step];
    const end = i === n - 1 ? [x2, y2] : at(Math.cos(b), Math.sin(b));
    res.push(
      cmd(
        "CubicTo",
        ...at(Math.cos(a) - t * Math.sin(a), Math.sin(a) + t * Math.cos(a)),
        ...at(Math.cos(b) + t * Math.sin(b), Math.sin(b) - t * Math.cos(b)),
        ...end,
      ),
    );
  }
  return res;
}

function path(d) {
  const res = [];
  let [x, y, sx, sy, qx, qy] = [0, 0, 0, 0, 0, 0];
  let last = "";
  for (const [, letter, rest] of d.matchAll(/([a-zA-Z])([^a-zA-Z]*)/g)) {
    const kind = letter.toUpperCase();
    const rel = letter !== kind;
    if (kind === "Z") {
      res.push("Close");
      [x, y] = [sx, sy];
      last = kind;
      continue;
    }
    // Flags of an arc may be written without a space after them.
    const v = [];
    const re = /[-+]?(?:\d*\.\d+|\d+\.?)(?:e[-+]?\d+)?/gy;
    const text = rest.replace(/,/g, " ");
    let i = 0;
    while (i < text.length) {
      if (text[i] === " " || text[i] === "\n") {
        i++;
        continue;
      }
      if (kind === "A" && (v.length % 7 === 3 || v.length % 7 === 4)) {
        v.push(Number(text[i]));
        i++;
        continue;
      }
      re.lastIndex = i;
      const m = re.exec(text);
      if (!m) throw new Error("bad path: " + d);
      v.push(Number(m[0]));
      i = re.lastIndex;
    }
    const size = { M: 2, L: 2, H: 1, V: 1, C: 6, S: 4, Q: 4, T: 2, A: 7 }[kind];
    if (!size || v.length % size) throw new Error("bad path: " + d);
    for (let k = 0; k < v.length; k += size) {
      const a = v.slice(k, k + size);
      const [ox, oy] = rel ? [x, y] : [0, 0];
      if (kind === "H") [x] = [a[0] + ox];
      else if (kind === "V") [y] = [a[0] + oy];
      if (kind === "H" || kind === "V") {
        res.push(cmd("LineTo", x, y));
      } else if (kind === "A") {
        const [ex, ey] = [a[5] + ox, a[6] + oy];
        res.push(...arc(x, y, a[0], a[1], a[2], a[3] === 1, a[4] === 1, ex, ey));
        [x, y] = [ex, ey];
      } else {
        const p = a.map((n, j) => n + (j % 2 ? oy : ox));
        if (kind === "M") {
          [x, y] = p;
          if (k === 0) [sx, sy] = p;
          res.push(cmd(k === 0 ? "MoveTo" : "LineTo", x, y));
        } else if (kind === "L") {
          [x, y] = p;
          res.push(cmd("LineTo", x, y));
        } else if (kind === "C" || kind === "S") {
          const one =
            kind === "C" ? p.splice(0, 2) : "CS".includes(last) && last ? [2 * x - qx, 2 * y - qy] : [x, y];
          res.push(cmd("CubicTo", ...one, ...p));
          [qx, qy, x, y] = p;
        } else {
          const q = kind === "Q" ? p.splice(0, 2) : "QT".includes(last) && last ? [2 * x - qx, 2 * y - qy] : [x, y];
          [qx, qy] = q;
          const [ex, ey] = p;
          const mid = (u, w) => u + (2 / 3) * (w - u);
          res.push(cmd("CubicTo", mid(x, qx), mid(y, qy), mid(ex, qx), mid(ey, qy), ex, ey));
          [x, y] = [ex, ey];
        }
      }
      last = kind;
    }
  }
  return res;
}

function outline([tag, a]) {
  const n = (k) => Number(a[k] ?? 0);
  switch (tag) {
    case "path":
      return path(a.d);
    case "circle":
      return [cmd("Circle", n("cx"), n("cy"), n("r"))];
    case "ellipse": {
      const [x, y, rx, ry] = [n("cx"), n("cy"), n("rx"), n("ry")];
      return [
        cmd("MoveTo", x - rx, y),
        ...arc(x - rx, y, rx, ry, 0, false, true, x + rx, y),
        ...arc(x + rx, y, rx, ry, 0, false, true, x - rx, y),
        "Close",
      ];
    }
    case "rect":
      return [cmd("Rect", n("x"), n("y"), n("width"), n("height"), Number(a.rx ?? a.ry ?? 0))];
    case "line":
      return [cmd("MoveTo", n("x1"), n("y1")), cmd("LineTo", n("x2"), n("y2"))];
    case "polyline":
    case "polygon": {
      const p = a.points.trim().split(/[\s,]+/).map(Number);
      const res = [];
      for (let i = 0; i < p.length; i += 2) res.push(cmd(i ? "LineTo" : "MoveTo", p[i], p[i + 1]));
      if (tag === "polygon") res.push("Close");
      return res;
    }
    default:
      throw new Error("no outline for <" + tag + ">");
  }
}

const paths = [];
for (const icon of icons) {
  const file = join(source, "dist", "esm", "icons", (icon.lucide ?? icon.name) + ".js");
  const code = readFileSync(file, "utf8");
  const alias = /from '\.\/(.+)\.js'/.exec(code.includes("__iconNode = ") ? "" : code);
  const text = alias ? readFileSync(join(dirname(file), alias[1] + ".js"), "utf8") : code;
  const node = /__iconNode = (\[[\s\S]*?\n?\]);/.exec(text);
  if (!node) throw new Error("no outline in " + file);
  const shapes = JSON.parse(
    node[1]
      .replace(/([{,]\s*)([a-zA-Z0-9]+):/g, '$1"$2":')
      .replace(/,(\s*[\]}])/g, "$1"),
  );
  paths.push([icon.id, shapes.flatMap(outline)]);
}

const head = "// Written by scripts/icons/generate.mjs. Do not edit; change icons.json.\n\n";
let id = head + "///|\n/// The line icons of the kit, by what they show.\n#derive(Eq, Hash, Debug)\npub(all) enum IconId {\n";
for (const [group, list] of Object.entries(groups)) {
  id += "  // " + group + "\n" + list.map((i) => "  " + i.id + "\n").join("");
}
id += "}\n\n///|\n/// Return all registered icon identifiers.\npub fn all_icon_ids() -> Array[IconId] {\n  [\n";
id += icons.map((i) => "    " + i.id + ",\n").join("") + "  ]\n}\n\n";
id += "///|\n/// Canonical kebab-case Lucide icon name.\npub fn IconId::name(self : IconId) -> String {\n  match self {\n";
id += icons.map((i) => `    ${i.id} => "${i.name}"\n`).join("") + "  }\n}\n\n";
id += `///|
/// The \`IconId\` of a name: the one from \`IconId::name\`, or the one Lucide
/// uses today where that differs (\`pencil\` for \`edit\`).
pub fn IconId::from_name(name : String) -> IconId? {
  match name {
${icons
  .filter((i) => i.lucide && !icons.some((o) => o.name === i.lucide))
  .map((i) => `    "${i.lucide}" => return Some(${i.id})\n`)
  .join("")}    _ => ()
  }
  for id in all_icon_ids() {
    if id.name() == name {
      return Some(id)
    }
  }
  None
}

///|
/// Optional Apple SF Symbols equivalent name for native macOS/iOS rendering.
pub fn IconId::sf_symbol(self : IconId) -> String? {
  match self {
`;
id += icons.map((i) => `    ${i.id} => Some("${i.sf}")\n`).join("") + "  }\n}\n";
writeFileSync(join(out, "id.mbt"), id);

let table = head + `// Outlines from Lucide ${version} (https://lucide.dev), ISC licence.

///|
fn icon_cmds(id : IconId) -> Array[PathCmd] {
  match id {
`;
for (const [name, cmds] of paths) table += `    ${name} => [${cmds.join(", ")}]\n`;
table += "  }\n}\n";
writeFileSync(join(out, "lucide_paths.mbt"), table);
console.log(`${icons.length} icons from Lucide ${version}`);
