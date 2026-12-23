// Builds assets/catalog/models_catalog.json from live Hugging Face metadata.
//
// For every selected GGUF file this script verifies:
//  - repository availability (public, not gated) and license tag via the HF API
//  - exact file size and LFS SHA-256 checksum (served by Hugging Face LFS)
//  - GGUF architecture metadata (context length, layers, KV heads, head dims)
//    by reading the first few MB of the real file through an HTTP range request
//
// Run: node tool/build_catalog.mjs
// Output: assets/catalog/models_catalog.json (plus a readable summary on stdout)

import fs from 'node:fs';

const VERIFIED_AT = new Date().toISOString().slice(0, 10);

const LICENSES = {
  'apache-2.0': { name: 'Apache License 2.0', url: 'https://www.apache.org/licenses/LICENSE-2.0' },
  'llama3.2': { name: 'Llama 3.2 Community License', url: 'https://www.llama.com/llama3_2/license/' },
  'gemma': { name: 'Gemma Terms of Use', url: 'https://ai.google.dev/gemma/terms' },
  'qwen-research': { name: 'Qwen Research License', url: 'https://huggingface.co/Qwen/Qwen2.5-3B-Instruct/blob/main/LICENSE' },
};

const FAMILY_INFO = {
  'SmolLM2 135M Instruct': {
    family: 'SmolLM2', developer: 'Hugging Face', parameters: 134515008, parameterLabel: '135M',
    languages: ['English'], capabilities: ['Chat', 'Instruction following', 'Short summaries'],
    description: 'Ultra-compact instruction-tuned model designed for on-device use. Best for short answers and simple tasks where memory is extremely limited.',
  },
  'SmolLM2 360M Instruct': {
    family: 'SmolLM2', developer: 'Hugging Face', parameters: 361821120, parameterLabel: '360M',
    languages: ['English'], capabilities: ['Chat', 'Instruction following', 'Summarization'],
    description: 'Small model with stronger writing and reasoning than 135M while still comfortable on entry-level phones.',
  },
  'SmolLM2 1.7B Instruct': {
    family: 'SmolLM2', developer: 'Hugging Face', parameters: 1711376384, parameterLabel: '1.7B',
    languages: ['English', 'Basic multilingual'], capabilities: ['Chat', 'Reasoning', 'Summarization', 'Basic coding'],
    description: 'Mid-size SmolLM2 model offering noticeably better reasoning and writing for phones with more available memory.',
  },
  'SmolLM3 3B': {
    family: 'SmolLM3', developer: 'Hugging Face', parameters: 3075098624, parameterLabel: '3B',
    languages: ['English', 'French', 'Spanish', 'German', 'Italian', 'Portuguese'], capabilities: ['Chat', 'Reasoning', 'Multilingual', 'Coding'],
    description: '3B multilingual reasoning model from Hugging Face. Needs a device with generous free memory and benefits from a smaller quantization.',
  },
  'Llama 3.2 1B Instruct': {
    family: 'Llama 3.2', developer: 'Meta', parameters: 1235814432, parameterLabel: '1B',
    languages: ['English', 'German', 'French', 'Italian', 'Portuguese', 'Hindi', 'Spanish', 'Thai'], capabilities: ['Chat', 'Instruction following', 'Summarization', 'Multilingual'],
    description: 'Meta\'s compact Llama 3.2 instruction model. Well-rounded multilingual chat for lightweight devices.',
  },
  'Llama 3.2 3B Instruct': {
    family: 'Llama 3.2', developer: 'Meta', parameters: 3212749888, parameterLabel: '3B',
    languages: ['English', 'German', 'French', 'Italian', 'Portuguese', 'Hindi', 'Spanish', 'Thai'], capabilities: ['Chat', 'Reasoning', 'Summarization', 'Multilingual'],
    description: 'Larger Llama 3.2 instruction model with better reasoning and writing. Recommended for devices with ample available RAM.',
  },
  'Gemma 2 2B IT': {
    family: 'Gemma 2', developer: 'Google', parameters: 2614341888, parameterLabel: '2B',
    languages: ['English', 'Basic multilingual'], capabilities: ['Chat', 'Q&A', 'Summarization', 'Reasoning'],
    description: 'Instruction-tuned Gemma 2 model. Solid general chat quality for balanced devices; uses sliding-window attention in some layers.',
  },
  'Gemma 3 1B IT': {
    family: 'Gemma 3', developer: 'Google', parameters: 999885952, parameterLabel: '1B',
    languages: ['140+ languages'], capabilities: ['Chat', 'Multilingual', 'Summarization', 'Basic coding'],
    description: 'Lightweight Gemma 3 instruction model with broad language coverage. Text-only GGUF (no vision projector bundled).',
  },
  'Gemma 3 4B IT': {
    family: 'Gemma 3', developer: 'Google', parameters: 3880099328, parameterLabel: '4B',
    languages: ['140+ languages'], capabilities: ['Chat', 'Reasoning', 'Multilingual', 'Coding'],
    description: 'Largest model in the catalog. Strong multilingual chat and reasoning for high-memory devices; use Q4 or smaller quants. Text-only.',
  },
  'Qwen2.5 0.5B Instruct': {
    family: 'Qwen2.5', developer: 'Alibaba Qwen', parameters: 630167424, parameterLabel: '0.5B',
    languages: ['29+ languages'], capabilities: ['Chat', 'Multilingual', 'Structured output', 'Basic coding'],
    description: 'Official Qwen2.5 instruction model. Very small footprint with good instruction following and multilingual support.',
  },
  'Qwen2.5 1.5B Instruct': {
    family: 'Qwen2.5', developer: 'Alibaba Qwen', parameters: 1777088000, parameterLabel: '1.5B',
    languages: ['29+ languages'], capabilities: ['Chat', 'Multilingual', 'Coding', 'Structured output'],
    description: 'Official Qwen2.5 instruction model with strong coding and multilingual ability for balanced devices.',
  },
  'Qwen3 0.6B': {
    family: 'Qwen3', developer: 'Alibaba Qwen', parameters: 596049920, parameterLabel: '0.6B',
    languages: ['119 languages'], capabilities: ['Chat', 'Reasoning', 'Multilingual', 'Coding'],
    description: 'Small Qwen3 model that can produce step-by-step thinking before answering. Latest generation, efficient on lightweight devices.',
  },
  'Qwen3 1.7B': {
    family: 'Qwen3', developer: 'Alibaba Qwen', parameters: 1720574976, parameterLabel: '1.7B',
    languages: ['119 languages'], capabilities: ['Chat', 'Reasoning', 'Multilingual', 'Coding'],
    description: 'Balanced Qwen3 model with hybrid thinking. Good reasoning per byte; needs a device with sufficient free RAM.',
  },
  'Qwen3 4B': {
    family: 'Qwen3', developer: 'Alibaba Qwen', parameters: 4022468096, parameterLabel: '4B',
    languages: ['119 languages'], capabilities: ['Chat', 'Reasoning', 'Multilingual', 'Coding'],
    description: 'Advanced Qwen3 model for high-memory phones. Strong reasoning and coding but loads slowly on low-end hardware.',
  },
  'TinyLlama 1.1B Chat': {
    family: 'TinyLlama', developer: 'TinyLlama (Apache-2.0)', parameters: 1100048384, parameterLabel: '1.1B',
    languages: ['English'], capabilities: ['Chat', 'Summarization', 'Basic instruction following'],
    description: 'Well-known compact llama-architecture chat model. A lightweight fallback; prefer newer models when they fit your device.',
  },
};

// repo, files (quant -> exact filename), base model name, license id, extra details
const SELECTION = [
  { name: 'SmolLM2 135M Instruct', repo: 'bartowski/SmolLM2-135M-Instruct-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'SmolLM2-135M-Instruct-Q4_K_M.gguf', 'Q4_0': 'SmolLM2-135M-Instruct-Q4_0.gguf', 'Q8_0': 'SmolLM2-135M-Instruct-Q8_0.gguf' } },
  { name: 'SmolLM2 360M Instruct', repo: 'bartowski/SmolLM2-360M-Instruct-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'SmolLM2-360M-Instruct-Q4_K_M.gguf', 'Q4_0': 'SmolLM2-360M-Instruct-Q4_0.gguf', 'Q8_0': 'SmolLM2-360M-Instruct-Q8_0.gguf' } },
  { name: 'SmolLM2 1.7B Instruct', repo: 'bartowski/SmolLM2-1.7B-Instruct-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'SmolLM2-1.7B-Instruct-Q4_K_M.gguf', 'Q4_0': 'SmolLM2-1.7B-Instruct-Q4_0.gguf', 'Q2_K': 'SmolLM2-1.7B-Instruct-Q2_K.gguf' } },
  { name: 'SmolLM3 3B', repo: 'unsloth/SmolLM3-3B-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'SmolLM3-3B-Q4_K_M.gguf', 'Q4_0': 'SmolLM3-3B-Q4_0.gguf' } },
  { name: 'Llama 3.2 1B Instruct', repo: 'bartowski/Llama-3.2-1B-Instruct-GGUF', license: 'llama3.2', files: { 'Q4_K_M': 'Llama-3.2-1B-Instruct-Q4_K_M.gguf', 'Q4_0': 'Llama-3.2-1B-Instruct-Q4_0.gguf', 'Q8_0': 'Llama-3.2-1B-Instruct-Q8_0.gguf' } },
  { name: 'Llama 3.2 3B Instruct', repo: 'bartowski/Llama-3.2-3B-Instruct-GGUF', license: 'llama3.2', files: { 'Q4_K_M': 'Llama-3.2-3B-Instruct-Q4_K_M.gguf', 'Q4_0': 'Llama-3.2-3B-Instruct-Q4_0.gguf' } },
  { name: 'Gemma 2 2B IT', repo: 'bartowski/gemma-2-2b-it-GGUF', license: 'gemma', files: { 'Q4_K_M': 'gemma-2-2b-it-Q4_K_M.gguf', 'Q5_K_M': 'gemma-2-2b-it-Q5_K_M.gguf' } },
  { name: 'Gemma 3 1B IT', repo: 'unsloth/gemma-3-1b-it-GGUF', license: 'gemma', files: { 'Q4_K_M': 'gemma-3-1b-it-Q4_K_M.gguf', 'Q4_0': 'gemma-3-1b-it-Q4_0.gguf', 'Q8_0': 'gemma-3-1b-it-Q8_0.gguf' } },
  { name: 'Gemma 3 4B IT', repo: 'unsloth/gemma-3-4b-it-GGUF', license: 'gemma', files: { 'Q4_K_M': 'gemma-3-4b-it-Q4_K_M.gguf', 'Q4_0': 'gemma-3-4b-it-Q4_0.gguf', 'Q6_K': 'gemma-3-4b-it-Q6_K.gguf' } },
  { name: 'Qwen2.5 0.5B Instruct', repo: 'Qwen/Qwen2.5-0.5B-Instruct-GGUF', license: 'apache-2.0', files: { 'Q4_0': 'qwen2.5-0.5b-instruct-q4_0.gguf', 'Q4_K_M': 'qwen2.5-0.5b-instruct-q4_k_m.gguf', 'Q8_0': 'qwen2.5-0.5b-instruct-q8_0.gguf' } },
  { name: 'Qwen2.5 1.5B Instruct', repo: 'Qwen/Qwen2.5-1.5B-Instruct-GGUF', license: 'apache-2.0', files: { 'Q4_0': 'qwen2.5-1.5b-instruct-q4_0.gguf', 'Q4_K_M': 'qwen2.5-1.5b-instruct-q4_k_m.gguf', 'Q8_0': 'qwen2.5-1.5b-instruct-q8_0.gguf' } },
  { name: 'Qwen3 0.6B', repo: 'unsloth/Qwen3-0.6B-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'Qwen3-0.6B-Q4_K_M.gguf', 'Q4_0': 'Qwen3-0.6B-Q4_0.gguf', 'Q2_K': 'Qwen3-0.6B-Q2_K.gguf' } },
  { name: 'Qwen3 1.7B', repo: 'unsloth/Qwen3-1.7B-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'Qwen3-1.7B-Q4_K_M.gguf', 'Q4_0': 'Qwen3-1.7B-Q4_0.gguf' } },
  { name: 'Qwen3 4B', repo: 'unsloth/Qwen3-4B-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'Qwen3-4B-Q4_K_M.gguf' } },
  { name: 'TinyLlama 1.1B Chat', repo: 'TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF', license: 'apache-2.0', files: { 'Q4_K_M': 'tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf', 'Q4_0': 'tinyllama-1.1b-chat-v1.0.Q4_0.gguf', 'Q5_K_M': 'tinyllama-1.1b-chat-v1.0.Q5_K_M.gguf' } },
];

function slugify(name, quant) {
  return (name + ' ' + quant).toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
}

// ---- Minimal GGUF header/metadata reader -----------------------------------
function readGgufMetadata(buf) {
  let o = 0;
  if (buf.toString('ascii', 0, 4) !== 'GGUF') throw new Error('not GGUF');
  o = 4;
  const version = buf.readUInt32LE(o); o += 4;
  o += 8; // tensor_count
  const kvCount = Number(buf.readBigUInt64LE(o)); o += 8;
  const meta = {};
  const readString = () => {
    const len = Number(buf.readBigUInt64LE(o)); o += 8;
    if (o + len > buf.length) throw new Error('string out of range');
    const s = buf.toString('utf8', o, o + len); o += len; return s;
  };
  const readValue = (type) => {
    switch (type) {
      case 0: { const v = buf.readUInt8(o); o += 1; return v; }
      case 1: { const v = buf.readInt8(o); o += 1; return v; }
      case 2: { const v = buf.readUInt16LE(o); o += 2; return v; }
      case 3: { const v = buf.readInt16LE(o); o += 2; return v; }
      case 4: { const v = buf.readUInt32LE(o); o += 4; return v; }
      case 5: { const v = buf.readInt32LE(o); o += 4; return v; }
      case 6: { const v = buf.readFloatLE(o); o += 4; return v; }
      case 7: { const v = buf.readUInt8(o) !== 0; o += 1; return v; }
      case 8: return readString();
      case 9: {
        const t = buf.readUInt32LE(o); o += 4;
        const n = Number(buf.readBigUInt64LE(o)); o += 8;
        if (t === 8) {
          // skip token strings quickly without decoding
          for (let i = 0; i < n; i++) { const len = Number(buf.readBigUInt64LE(o)); o += 8 + len; }
          return null;
        }
        const arr = [];
        const want = t === 4 || t === 5 || t === 6 || t === 10 || t === 11 || t === 12;
        for (let i = 0; i < n; i++) {
          const v = readValue(t);
          if (want && arr.length < 512) arr.push(v);
        }
        return arr;
      }
      case 10: { const v = Number(buf.readBigUInt64LE(o)); o += 8; return v; }
      case 11: { const v = Number(buf.readBigInt64LE(o)); o += 8; return v; }
      case 12: { const v = buf.readDoubleLE(o); o += 8; return v; }
      default: throw new Error('unknown GGUF value type ' + type);
    }
  };
  const wantedRe = /^(general\.|llama\.|qwen2\.|qwen3\.|gemma2\.|gemma3\.|smollm3\.)/;
  for (let i = 0; i < kvCount; i++) {
    if (o + 16 > buf.length) throw new Error('metadata truncated');
    const key = readString();
    const type = buf.readUInt32LE(o); o += 4;
    if (wantedRe.test(key) && !/tokenizer\.|\.tokens$|\.scores$|\.token_type$/.test(key)) {
      const v = readValue(type);
      if (typeof v === 'string' || typeof v === 'number' || typeof v === 'boolean' || Array.isArray(v)) meta[key] = v;
    } else {
      readValue(type);
    }
  }
  return { version, tensorCount: 0, kvCount, meta };
}

async function fetchGgufRange(url, sizes = [3_000_000, 12_000_000, 48_000_000]) {
  let lastErr = null;
  for (const bytes of sizes) {
    const res = await fetch(url, { headers: { Range: `bytes=0-${bytes - 1}` }, redirect: 'follow' });
    if (!res.ok && res.status !== 206) throw new Error(`range fetch HTTP ${res.status}`);
    const buf = Buffer.from(await res.arrayBuffer());
    try {
      const parsed = readGgufMetadata(buf);
      return { parsed, bytes: buf.length };
    } catch (e) {
      lastErr = e;
      // Metadata block can be larger than the requested range (tokenizer tables).
      if (buf.length < bytes) break;
    }
  }
  throw lastErr || new Error('could not read GGUF metadata');
}

function num(v) {
  if (Array.isArray(v)) return Math.max(...v.filter((x) => typeof x === 'number'));
  return typeof v === 'number' ? v : null;
}

function categoryFor(params) {
  if (params <= 500_000_000) return 'ultraLightweight';
  if (params <= 1_500_000_000) return 'lightweight';
  if (params <= 3_000_000_000) return 'balanced';
  return 'advanced';
}

const entries = [];
const report = [];

for (const sel of SELECTION) {
  const info = FAMILY_INFO[sel.name];
  if (!info) throw new Error('missing family info: ' + sel.name);
  const lic = LICENSES[sel.license];
  const apiRes = await fetch(`https://huggingface.co/api/models/${sel.repo}?blobs=true`);
  if (!apiRes.ok) throw new Error(`HF API ${sel.repo} -> ${apiRes.status}`);
  const api = await apiRes.json();
  if (api.gated && api.gated !== 'false') throw new Error(`repo is gated: ${sel.repo}`);
  const tagLicense = (api.tags || []).find((t) => t.startsWith('license:'));
  const apiLicense = api.cardData?.license;
  if (apiLicense && apiLicense !== sel.license) throw new Error(`license mismatch for ${sel.repo}: api=${apiLicense} expected=${sel.license}`);
  const siblings = api.siblings || [];
  const arch = api.gguf?.architecture || null;
  const hfTotal = api.gguf?.total || info.parameters;

  for (const [quant, fileName] of Object.entries(sel.files)) {
    const sib = siblings.find((s) => s.rfilename === fileName);
    if (!sib) { console.log(`!! missing ${sel.repo}/${fileName}`); continue; }
    const size = sib.lfs?.size || sib.size;
    const sha = sib.lfs?.sha256 || sib.lfs?.oid;
    if (!size || !sha || !/^[0-9a-f]{64}$/i.test(sha)) throw new Error(`no LFS sha256 for ${sel.repo}/${fileName}`);
    const url = `https://huggingface.co/${sel.repo}/resolve/main/${encodeURIComponent(fileName)}`;

    let kvBytesPerToken = 0;
    let contextLength = 0;
    let archName = arch || null;
    try {
      const { parsed, bytes } = await fetchGgufRange(url);
      const meta = parsed.meta;
      archName = meta['general.architecture'] || archName;
      const a = archName;
      contextLength = num(meta[`${a}.context_length`]) || contextLength;
      const blockCount = num(meta[`${a}.block_count`]);
      const headCount = num(meta[`${a}.attention.head_count`]);
      const headCountKv = num(meta[`${a}.attention.head_count_kv`]) || headCount;
      const embedding = num(meta[`${a}.embedding_length`]);
      const keyLength = num(meta[`${a}.attention.key_length`]) || (embedding && headCount ? Math.round(embedding / headCount) : null);
      const valueLength = num(meta[`${a}.attention.value_length`]) || keyLength;
      if (!blockCount || !headCountKv || !keyLength || !valueLength) {
        throw new Error(`incomplete attention metadata (blocks=${blockCount} kv_heads=${headCountKv} k=${keyLength} v=${valueLength})`);
      }
      // K and V caches, fp16 (2 bytes), one token position, per layer (max across per-layer arrays).
      kvBytesPerToken = blockCount * headCountKv * (keyLength + valueLength) * 2;
      if (parsed.meta['general.name']) meta['general.name'] = parsed.meta['general.name'];
      console.log(`ok ${sel.repo}/${fileName}: metadata header read from first ${(bytes / 1048576).toFixed(1)} MB, kv=${(kvBytesPerToken / 1024).toFixed(1)} KiB/token`);
    } catch (e) {
      throw new Error(`metadata verification failed ${sel.repo}/${fileName}: ${e.message}`);
    }

    const params = hfTotal;
    const entry = {
      id: slugify(sel.name, quant),
      name: sel.name,
      family: info.family,
      developer: info.developer,
      parameters: params,
      parameterLabel: info.parameterLabel,
      quantization: quant,
      category: categoryFor(params),
      repoId: sel.repo,
      fileName,
      downloadSizeBytes: size,
      sha256: sha.toLowerCase(),
      contextLength,
      architecture: archName,
      kvBytesPerToken,
      languages: info.languages,
      capabilities: info.capabilities,
      license: sel.license,
      licenseName: lic.name,
      licenseUrl: lic.url,
      repoUrl: `https://huggingface.co/${sel.repo}`,
      description: info.description,
      verifiedAt: VERIFIED_AT,
    };
    entries.push(entry);
    report.push(`${entry.id.padEnd(40)} ${(size / 1048576).toFixed(0).padStart(5)} MB  ctx=${contextLength}  kv/tok=${(kvBytesPerToken / 1024).toFixed(1)}KiB  arch=${archName}  lic=${sel.license}`);
  }
}

// Sort: family order as selected, then quant order.
entries.sort((a, b) => a.id.localeCompare(b.id));
const catalog = {
  schemaVersion: 1,
  generatedAt: new Date().toISOString(),
  source: 'Hugging Face Hub (public repositories, LFS SHA-256 and GGUF metadata verified by tool/build_catalog.mjs)',
  checksumPolicy: 'Downloads are verified against sha256 before installation. URLs are restricted to allowlisted repository entries in this catalog.',
  estimatedRamFormula: 'weights + kvBytesPerToken * contextLength + scratchBuffers, with scratchBuffers = max(64 MiB, 12% of weights). Estimates are conservative and not a guarantee.',
  models: entries,
};
fs.mkdirSync('assets/catalog', { recursive: true });
fs.writeFileSync('assets/catalog/models_catalog.json', JSON.stringify(catalog, null, 2));
console.log(report.join('\n'));
console.log(`\nWrote ${entries.length} verified models -> assets/catalog/models_catalog.json`);
