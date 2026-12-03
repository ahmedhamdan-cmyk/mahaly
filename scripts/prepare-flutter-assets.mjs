import fs from 'fs';
import path from 'path';

const rootDir = process.cwd();
const distDir = path.join(rootDir, 'dist');
const dataDbFile = path.join(rootDir, 'data', 'sahl-db.json');
const iconPngFile = path.join(rootDir, 'public', 'pwa-512x512.png');
const flutterAssetsDir = path.join(rootDir, 'flutter_app', 'assets');
const flutterWebDir = path.join(flutterAssetsDir, 'web');

if (!fs.existsSync(distDir)) {
  throw new Error('dist/ directory not found. Run `npm run build` or `vite build` first.');
}

function buildIcoFromPng(pngBuffer) {
  let width = 0;
  let height = 0;
  if (
    pngBuffer.length > 24 &&
    pngBuffer[0] === 0x89 &&
    pngBuffer[1] === 0x50 &&
    pngBuffer[2] === 0x4e &&
    pngBuffer[3] === 0x47
  ) {
    const w = pngBuffer.readUInt32BE(16);
    const h = pngBuffer.readUInt32BE(20);
    if (w > 0 && w <= 256) width = w === 256 ? 0 : w;
    if (h > 0 && h <= 256) height = h === 256 ? 0 : h;
  }

  const header = Buffer.alloc(6);
  header.writeUInt16LE(0, 0);
  header.writeUInt16LE(1, 2);
  header.writeUInt16LE(1, 4);

  const entry = Buffer.alloc(16);
  entry.writeUInt8(width & 0xff, 0);
  entry.writeUInt8(height & 0xff, 1);
  entry.writeUInt8(0, 2);
  entry.writeUInt8(0, 3);
  entry.writeUInt16LE(1, 4);
  entry.writeUInt16LE(32, 6);
  entry.writeUInt32LE(pngBuffer.length, 8);
  entry.writeUInt32LE(22, 12);

  return Buffer.concat([header, entry, pngBuffer]);
}

fs.rmSync(flutterWebDir, { recursive: true, force: true });
fs.mkdirSync(flutterWebDir, { recursive: true });

fs.cpSync(distDir, flutterWebDir, {
  recursive: true,
  filter: (src) => {
    const rel = path.relative(distDir, src).replace(/\\/g, '/');
    return !rel.startsWith('assets/aistudio');
  },
});

if (fs.existsSync(dataDbFile)) {
  fs.copyFileSync(dataDbFile, path.join(flutterWebDir, 'seed-db.json'));
}

const iconIcoPngFile = path.join(rootDir, 'public', 'pwa-192x192.png');

if (fs.existsSync(iconPngFile)) {
  fs.writeFileSync(path.join(flutterAssetsDir, 'app_icon.png'), fs.readFileSync(iconPngFile));
}
if (fs.existsSync(iconIcoPngFile)) {
  fs.writeFileSync(
    path.join(flutterAssetsDir, 'app_icon.ico'),
    buildIcoFromPng(fs.readFileSync(iconIcoPngFile))
  );
} else if (fs.existsSync(iconPngFile)) {
  fs.writeFileSync(
    path.join(flutterAssetsDir, 'app_icon.ico'),
    buildIcoFromPng(fs.readFileSync(iconPngFile))
  );
}

let appVersion = '1.1.0';
let appName = 'ابو عمر لإدارة الأعمال';
let appShortName = 'ابو عمر';
let appTitle = 'ابو عمر لإدارة الأعمال';

try {
  const pkg = JSON.parse(fs.readFileSync(path.join(rootDir, 'package.json'), 'utf8'));
  if (pkg?.version) appVersion = String(pkg.version);
  if (pkg?.description) appTitle = String(pkg.description);
} catch {
  // Keep defaults
}

try {
  if (fs.existsSync(dataDbFile)) {
    const db = JSON.parse(fs.readFileSync(dataDbFile, 'utf8'));
    const s = db?.settings;
    if (s?.appName && String(s.appName).trim()) {
      appName = String(s.appName).trim();
      appTitle = `${appName} — إدارة المخازن والمحلات`;
    }
    if (s?.appShortName && String(s.appShortName).trim()) {
      appShortName = String(s.appShortName).trim();
    }
  }
} catch {
  // Keep defaults
}

fs.writeFileSync(
  path.join(flutterAssetsDir, 'app-meta.json'),
  JSON.stringify(
    {
      version: appVersion,
      appName,
      appShortName,
      appTitle,
    },
    null,
    2
  ),
  'utf8'
);

// Sync all non-empty asset directories under assets/web/ into flutter_app/pubspec.yaml
const webAssetDirs = [];
function collectAssetDirs(dirPath) {
  const entries = fs.readdirSync(dirPath, { withFileTypes: true });
  const hasFiles = entries.some((e) => e.isFile());
  if (hasFiles) {
    const rel = path.relative(flutterAssetsDir, dirPath).replace(/\\/g, '/');
    webAssetDirs.push(`    - assets/${rel}/`);
  }
  for (const entry of entries) {
    if (entry.isDirectory()) {
      collectAssetDirs(path.join(dirPath, entry.name));
    }
  }
}
collectAssetDirs(flutterWebDir);

const pubspecPath = path.join(rootDir, 'flutter_app', 'pubspec.yaml');
if (fs.existsSync(pubspecPath)) {
  const pubspecRaw = fs.readFileSync(pubspecPath, 'utf8');
  const nextPubspec = pubspecRaw.replace(
    /([ \t]*# BEGIN WEB ASSETS\r?\n)[\s\S]*?([ \t]*# END WEB ASSETS)/,
    `$1${webAssetDirs.join('\n')}\n$2`
  );
  fs.writeFileSync(pubspecPath, nextPubspec, 'utf8');
}

console.log(`Prepared Flutter assets in ${flutterWebDir} (v${appVersion} - ${appName})`);
