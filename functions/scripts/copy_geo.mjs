// Copies the app's communes (assets/data/communes.json) next to the compiled
// functions: distances use the same centres as the app (CLAUDE.md §3).
import { copyFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
mkdirSync(join(here, '../data'), { recursive: true });
copyFileSync(join(here, '../../assets/data/communes.json'), join(here, '../data/communes.json'));
