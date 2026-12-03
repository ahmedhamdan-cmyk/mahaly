import fs from 'fs';
import path from 'path';

const rootDir = process.cwd();
const flutterDir = path.join(rootDir, 'flutter_app');
const assetsDir = path.join(flutterDir, 'assets');

let meta = {
  version: '1.1.0',
  appName: 'ابو عمر لإدارة الأعمال',
  appShortName: 'ابو عمر',
  appTitle: 'ابو عمر لإدارة الأعمال',
};

try {
  const metaPath = path.join(assetsDir, 'app-meta.json');
  if (fs.existsSync(metaPath)) {
    meta = { ...meta, ...JSON.parse(fs.readFileSync(metaPath, 'utf8')) };
  }
} catch {
  // Keep defaults
}

// 1. Configure Windows runner icon + window title if generated
const winRunnerDir = path.join(flutterDir, 'windows', 'runner');
if (fs.existsSync(winRunnerDir)) {
  const icoSrc = path.join(assetsDir, 'app_icon.ico');
  const icoDest = path.join(winRunnerDir, 'resources', 'app_icon.ico');
  if (fs.existsSync(icoSrc) && fs.existsSync(path.dirname(icoDest))) {
    fs.copyFileSync(icoSrc, icoDest);
  }

  const mainCpp = path.join(winRunnerDir, 'main.cpp');
  if (fs.existsSync(mainCpp)) {
    let cpp = fs.readFileSync(mainCpp, 'utf8');
    const escapedWideTitle = Array.from(meta.appName.replace(/["\\]/g, ''))
      .map((ch) => {
        const code = ch.codePointAt(0) ?? 32;
        return code > 127
          ? `\\u${code.toString(16).padStart(4, '0')}`
          : ch;
      })
      .join('');
    cpp = cpp.replace(
      /window\.Create\(L"[^"]*"/,
      `window.Create(L"${escapedWideTitle}"`
    );
    fs.writeFileSync(mainCpp, cpp, 'utf8');
  }
}

// 2. Configure macOS entitlements (allow localhost HttpServer & user-selected save files)
const macRunnerDir = path.join(flutterDir, 'macos', 'Runner');
if (fs.existsSync(macRunnerDir)) {
  for (const entName of ['DebugProfile.entitlements', 'Release.entitlements']) {
    const entPath = path.join(macRunnerDir, entName);
    if (!fs.existsSync(entPath)) continue;
    let plist = fs.readFileSync(entPath, 'utf8');
    const neededKeys = [
      ['com.apple.security.network.client', '<true/>'],
      ['com.apple.security.network.server', '<true/>'],
      ['com.apple.security.files.user-selected.read-write', '<true/>'],
    ];
    for (const [key, val] of neededKeys) {
      if (!plist.includes(key)) {
        plist = plist.replace(
          /<\/dict>/,
          `\t<key>${key}</key>\n\t${val}\n</dict>`
        );
      }
    }
    fs.writeFileSync(entPath, plist, 'utf8');
  }

  const infoPlistPath = path.join(macRunnerDir, 'Info.plist');
  if (fs.existsSync(infoPlistPath)) {
    let infoPlist = fs.readFileSync(infoPlistPath, 'utf8');
    if (!infoPlist.includes('NSAppTransportSecurity')) {
      infoPlist = infoPlist.replace(
        /<\/dict>/,
        `\t<key>NSAppTransportSecurity</key>\n\t<dict>\n\t\t<key>NSAllowsLocalNetworking</key>\n\t\t<true/>\n\t</dict>\n</dict>`
      );
      fs.writeFileSync(infoPlistPath, infoPlist, 'utf8');
    }
  }
}

// 3. Configure Android manifest (allow cleartext localhost & internet permission)
const androidManifest = path.join(
  flutterDir,
  'android',
  'app',
  'src',
  'main',
  'AndroidManifest.xml'
);
if (fs.existsSync(androidManifest)) {
  let manifest = fs.readFileSync(androidManifest, 'utf8');
  if (!manifest.includes('android.permission.INTERNET')) {
    manifest = manifest.replace(
      /<application/,
      `<uses-permission android:name="android.permission.INTERNET"/>\n    <application`
    );
  }
  if (!manifest.includes('android:usesCleartextTraffic')) {
    manifest = manifest.replace(
      /<application/,
      `<application\n        android:usesCleartextTraffic="true"`
    );
  }
  manifest = manifest.replace(
    /android:label="[^"]*"/,
    `android:label="${meta.appShortName.replace(/"/g, '')}"`
  );
  fs.writeFileSync(androidManifest, manifest, 'utf8');
}

console.log('Configured generated Flutter platform runners successfully.');
