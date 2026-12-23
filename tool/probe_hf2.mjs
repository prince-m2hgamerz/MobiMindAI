const repos = [
  'bartowski/SmolLM2-135M-Instruct-GGUF',
  'unsloth/SmolLM2-135M-Instruct-GGUF',
  'ggml-org/SmolLM2-135M-Instruct-GGUF',
  'bartowski/SmolLM2-360M-Instruct-GGUF',
  'unsloth/SmolLM2-360M-Instruct-GGUF',
  'bartowski/SmolLM2-1.7B-Instruct-GGUF',
  'unsloth/SmolLM2-1.7B-Instruct-GGUF',
  'unsloth/SmolLM3-3B-GGUF',
  'bartowski/SmolLM3-3B-GGUF',
  'ggml-org/SmolLM3-3B-GGUF',
  'TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF',
  'bartowski/google_gemma-3-4b-it-GGUF',
  'google/gemma-3-1b-it-qat-q4_0-gguf',
  'unsloth/gemma-3-1b-it-GGUF',
  'unsloth/gemma-3-4b-it-GGUF',
  'HuggingFaceTB/SmolLM2-1.7B-Instruct-GGUF',
];
const quants = ['Q2_K', 'Q3_K_M', 'Q4_K_M', 'Q4_0', 'Q5_K_M', 'Q6_K', 'Q8_0'];
for (const repo of repos) {
  try {
    const r = await fetch(`https://huggingface.co/api/models/${repo}?blobs=true`);
    if (!r.ok) { console.log(`XX ${repo} -> HTTP ${r.status}`); continue; }
    const j = await r.json();
    const ggufs = (j.siblings || []).filter((s) => s.rfilename.toLowerCase().endsWith('.gguf') && !s.rfilename.toLowerCase().includes('mmproj'));
    const matched = [];
    for (const q of quants) {
      const f = ggufs.find((s) => new RegExp(`[-.]${q.toLowerCase()}\\.gguf$`, 'i').test(s.rfilename));
      if (f) matched.push(`${q}=${f.rfilename}:${Math.round((f.lfs?.size || f.size || 0) / 1e6)}MB`);
    }
    console.log(`OK ${repo} | gated=${j.gated} | license=${j.cardData?.license ?? '?'} | tags=${(j.tags || []).filter((t) => t.startsWith('license:')).join(',')} | arch=${j.gguf?.architecture ?? '?'} | total=${j.gguf?.total ?? '?'}`);
    console.log('   ' + matched.join('\n   '));
  } catch (e) { console.log(`ER ${repo} -> ${e.message}`); }
}
