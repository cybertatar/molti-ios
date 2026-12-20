#!/usr/bin/env node
/**
 * Exports all tracks, sections, roadmap stages, diagnostic axes, lessons,
 * questions, and wireframe SVG illustrations from `uxuieducationminiapp`
 * into JSON bundles inside `UXTrainer/Resources/`.
 *
 * Usage:
 *   node scripts/sync-content.mjs [path-to-uxuieducationminiapp]
 */
import { execFileSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(__dirname, '..');
const sourceRepo = resolve(process.argv[2] ?? join(repoRoot, '..', 'uxuieducationminiapp'));

if (!existsSync(join(sourceRepo, 'content', 'index.ts'))) {
  console.error(`Source repository not found at: ${sourceRepo}`);
  process.exit(1);
}

const esbuildBin = join(sourceRepo, 'node_modules', '.bin', 'esbuild');
if (!existsSync(esbuildBin)) {
  console.error(`esbuild not found in ${sourceRepo}/node_modules. Run npm install in source repo first.`);
  process.exit(1);
}

const tmpDir = join(repoRoot, '.tmp-content-export');
mkdirSync(tmpDir, { recursive: true });

const entryFile = join(tmpDir, 'entry.ts');
const bundleFile = join(tmpDir, 'bundle.mjs');

writeFileSync(
  entryFile,
  `
export { tracks, sections, lessons, questions } from ${JSON.stringify(join(sourceRepo, 'content', 'index.ts'))};
export { ROADMAP_STAGES } from ${JSON.stringify(join(sourceRepo, 'src', 'roadmap.ts'))};
export { DIAGNOSTIC_AXES, DIAGNOSTIC_BUCKETS } from ${JSON.stringify(join(sourceRepo, 'src', 'diagnostic.ts'))};
export { illustrations } from ${JSON.stringify(join(sourceRepo, 'web', 'src', 'illustrations', 'index.ts'))};
`
);

try {
  execFileSync(
    esbuildBin,
    [entryFile, '--bundle', '--format=esm', '--platform=node', `--outfile=${bundleFile}`],
    { stdio: 'inherit' }
  );

  const mod = await import(pathToFileURL(bundleFile).href);

  const normalizedQuestions = mod.questions.map((q) => ({
    ...q,
    kind: q.kind ?? 'choice',
  }));

  const contentPayload = {
    version: 1,
    exportedAt: new Date().toISOString(),
    sections: mod.sections,
    tracks: mod.tracks,
    roadmapStages: mod.ROADMAP_STAGES,
    diagnosticAxes: mod.DIAGNOSTIC_AXES,
    diagnosticBuckets: mod.DIAGNOSTIC_BUCKETS,
    lessons: mod.lessons,
    questions: normalizedQuestions,
  };

  const resourcesDir = join(repoRoot, 'UXTrainer', 'Resources');
  mkdirSync(resourcesDir, { recursive: true });

  const contentPath = join(resourcesDir, 'content.json');
  const illustrationsPath = join(resourcesDir, 'illustrations.json');

  writeFileSync(contentPath, JSON.stringify(contentPayload));
  writeFileSync(illustrationsPath, JSON.stringify(mod.illustrations));

  // Copy Kegle brand avatars into Assets.xcassets
  const avatarMap = [
    ['avatar-mint.png', 'KeglMint'],
    ['avatar-blue.png', 'KeglBlue'],
    ['avatar-yellow.png', 'KeglYellow'],
    ['avatar-winter-night.png', 'KeglNight'],
  ];

  const assetsRoot = join(repoRoot, 'UXTrainer', 'Assets.xcassets');
  mkdirSync(assetsRoot, { recursive: true });
  writeFileSync(
    join(assetsRoot, 'Contents.json'),
    JSON.stringify({ info: { author: 'xcode', version: 1 } }, null, 2) + '\n'
  );

  for (const [srcName, assetName] of avatarMap) {
    const srcFile = join(sourceRepo, 'brand', srcName);
    if (!existsSync(srcFile)) continue;
    const imagesetDir = join(assetsRoot, `${assetName}.imageset`);
    mkdirSync(imagesetDir, { recursive: true });
    copyFileSync(srcFile, join(imagesetDir, srcName));
    writeFileSync(
      join(imagesetDir, 'Contents.json'),
      JSON.stringify(
        {
          images: [
            { filename: srcName, idiom: 'universal', scale: '1x' },
            { idiom: 'universal', scale: '2x' },
            { idiom: 'universal', scale: '3x' },
          ],
          info: { author: 'xcode', version: 1 },
        },
        null,
        2
      ) + '\n'
    );
  }

  // Also create AppIcon.appiconset from avatar-mint.png (upscaled or direct 1024 universal)
  const appIconDir = join(assetsRoot, 'AppIcon.appiconset');
  mkdirSync(appIconDir, { recursive: true });
  const mintSrc = join(sourceRepo, 'brand', 'avatar-mint.png');
  if (existsSync(mintSrc)) {
    copyFileSync(mintSrc, join(appIconDir, 'AppIcon.png'));
    writeFileSync(
      join(appIconDir, 'Contents.json'),
      JSON.stringify(
        {
          images: [
            {
              filename: 'AppIcon.png',
              idiom: 'universal',
              platform: 'ios',
              size: '1024x1024',
            },
          ],
          info: { author: 'xcode', version: 1 },
        },
        null,
        2
      ) + '\n'
    );
  }

  // Copy KeglMint into Widget assets too
  const widgetAssets = join(repoRoot, 'UXTrainerWidget', 'Assets.xcassets');
  mkdirSync(widgetAssets, { recursive: true });
  writeFileSync(
    join(widgetAssets, 'Contents.json'),
    JSON.stringify({ info: { author: 'xcode', version: 1 } }, null, 2) + '\n'
  );
  if (existsSync(mintSrc)) {
    const wImg = join(widgetAssets, 'KeglMint.imageset');
    mkdirSync(wImg, { recursive: true });
    copyFileSync(mintSrc, join(wImg, 'avatar-mint.png'));
    writeFileSync(
      join(wImg, 'Contents.json'),
      JSON.stringify(
        {
          images: [{ filename: 'avatar-mint.png', idiom: 'universal', scale: '1x' }],
          info: { author: 'xcode', version: 1 },
        },
        null,
        2
      ) + '\n'
    );
  }

  console.log(
    `Exported ${mod.tracks.length} tracks, ${mod.lessons.length} lessons, ${normalizedQuestions.length} questions, ${Object.keys(mod.illustrations).length} illustrations.`
  );
} finally {
  rmSync(tmpDir, { recursive: true, force: true });
}
