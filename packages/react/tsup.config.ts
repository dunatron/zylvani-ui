import { execFileSync } from 'node:child_process';
import { copyFile, readdir, readFile, writeFile } from 'node:fs/promises';
import { defineConfig } from 'tsup';

// Builds ESM JavaScript into dist/, emits .d.ts declarations with the
// TypeScript compiler itself (tsconfig.build.json), rewrites relative
// declaration imports to explicit .js extensions so NodeNext consumers can
// resolve them, and copies the component stylesheet next to them so
// consumers import built files only.
async function addDeclarationExtensions() {
  for (const file of await readdir('dist')) {
    if (!file.endsWith('.d.ts')) continue;
    const path = 'dist/' + file;
    const source = await readFile(path, 'utf8');
    const rewritten = source.replace(
      /(from\s+['"])(\.{1,2}\/[^'"]+?)(['"])/g,
      (match, start: string, specifier: string, end: string) =>
        /\.(js|mjs|cjs|json)$/.test(specifier) ? match : start + specifier + '.js' + end,
    );
    if (rewritten !== source) await writeFile(path, rewritten);
  }
}

export default defineConfig({
  entry: { index: 'src/index.ts' },
  format: ['esm'],
  sourcemap: true,
  clean: true,
  target: 'es2022',
  external: ['react', 'react-dom', 'react/jsx-runtime'],
  async onSuccess() {
    execFileSync('npx', ['tsc', '-p', 'tsconfig.build.json'], { stdio: 'inherit' });
    await addDeclarationExtensions();
    await copyFile('src/styles/zylvani-react.css', 'dist/styles.css');
  },
});
