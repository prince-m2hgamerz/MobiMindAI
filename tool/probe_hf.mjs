// Probe Hugging Face for verified GGUF artifacts (run during catalog curation).
const repos = [
  'HuggingFaceTB/SmolLM2-135M-Instruct-GGUF',
  'HuggingFaceTB/SmolLM2-360M-Instruct-GGUF',
  'HuggingFaceTB/SmolLM2-1.7B-Instruct-GGUF',
  'HuggingFaceTB/SmolLM3-3B-GGUF',
  'bartowski/Llama-3.2-1B-Instruct-GGUF',
  'bartowski/Llama-3.2-3B-Instruct-GGUF',
  'bartowski/gemma-2-2b-it-GGUF',
  'google/gemma-3-1b-it-qat-q4_0-gguf',
  'google/gemma-3-4b-it-qat-q4_0-gguf',
  'bartowski/google_gemma-3-1b-it-GGUF',
  'bartowski/google_gemma-3-4b-it-GGUF',
  'Qwen/Qwen2.5-0.5B-Instruct-GGUF',
  'Qwen/Qwen2.5-1.5B-Instruct-GGUF',
  'Qwen/Qwen2.5-3B-Instruct-GGUF',
  'Qwen/Qwen3-0.6B-GGUF',
  'Qwen/Qwen3-1.7B-GGUF',
  'Qwen/Qwen3-4B-GGUF',
  'unsloth/Qwen3-0.6B-GGUF',
  'unsloth/Qwen3-1.7B-GGUF',
  'unsloth/Qwen3-4B-GGUF',
  'bartowski/TinyLlama-1.1B-Chat-v1.0-GGUF',
  'TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF',
];
const quants = ['Q2_K', 'Q3_K_M', 'Q4_K_M', 'Q4_0', 'Q5_K_M', 'Q6_K', 'Q8_0'];
for (const repo of repos) {
  try {
    const r = await fetch(`https://huggingface.co/api/models/${repo}?blobs=true`);
    if (!r.ok) { console.log(`XX ${repo} -> HTTP ${r.status}`); continue; }
    const j = await r.json();
    const ggufs = (j.siblings || []).filter((s) => s.rfilename.toLowerCase().endsWith('.gguf'));
    const matched = [];
    for (const q of quants) {
      const f = ggufs.find((s) => s.rfilename.toLowerCase().endsWith(`-${q.toLowerCase()}.gguf`));
      if (f) matched.push(`${q}:${Math.round((f.lfs?.size || f.size || 0) / 1e6)}MB`);
    }
    const tags = (j.tags || []).filter((t) => t.startsWith('license:') || t === 'gguf').join(',');
    console.log(`OK ${repo} | lic=${j.cardData?.license ?? '?'} | arch=${j.gguf?.architecture ?? '?'} | ctx=${j.gguf?.context_length ?? '?'} | total=${j.gguf?.total ?? '?'} | ${matched.join(' ')}`);
    if (process.argv.includes('--files')) console.log('   files:', ggufs.map((s) => s.rfilename).join(', ').slice(0, 900));
  } catch (e) {
    console.log(`ER ${repo} -> ${e.message}`);
  }
}
