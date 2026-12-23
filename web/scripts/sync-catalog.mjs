import { copyFileSync, existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const source = resolve(__dirname, '../../assets/catalog/models_catalog.json');
const dest = resolve(__dirname, '../src/data/models_catalog.json');

if (!existsSync(source)) {
  console.error(`Source catalog not found at ${source}`);
  process.exit(1);
}

copyFileSync(source, dest);
console.log(`Synced models_catalog.json -> ${dest}`);
