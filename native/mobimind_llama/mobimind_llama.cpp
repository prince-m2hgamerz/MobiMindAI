// MobiMind AI - C ABI shim around llama.cpp for Dart FFI.
//
// The shim keeps all llama.cpp headers private to the native library and
// exposes a small, stable surface that Dart binds to. Generation is blocking
// and must be invoked from a background isolate; cancellation is thread-safe
// through mm_cancel().

#include "llama.h"

#include <algorithm>
#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

#if defined(_WIN32)
#define MM_API extern "C" __declspec(dllexport)
#else
#define MM_API extern "C" __attribute__((visibility("default")))
#endif

typedef int32_t (*mm_piece_callback)(const uint8_t * piece, int32_t len, int32_t token_id, void * user_data);

struct mm_model {
    llama_model * model = nullptr;
    const llama_vocab * vocab = nullptr;
    int32_t n_ctx_train = 0;
    int64_t n_params = 0;
    int64_t model_size = 0;
    int32_t n_embd = 0;
    int32_t n_layer = 0;
    int32_t n_head = 0;
    int32_t n_head_kv = 0;
    int32_t n_vocab = 0;
    std::string desc;
    std::string chat_template;
};

struct mm_engine {
    mm_model * m = nullptr;
    llama_context * ctx = nullptr;
    llama_batch_ext * batch = nullptr;
    std::atomic<bool> cancel { false };
    std::atomic<bool> busy { false };
    std::vector<llama_token> cached_tokens;
    int32_t n_ctx = 0;
    int32_t n_batch = 0;
    int32_t n_threads = 0;
    int32_t n_threads_batch = 0;
};

static void mm_set_error(char * err, int32_t err_len, const char * msg) {
    if (err != nullptr && err_len > 0) {
        std::snprintf(err, static_cast<size_t>(err_len), "%s", msg != nullptr ? msg : "");
    }
}

static void mm_log_callback(enum ggml_log_level level, const char * text, void * user_data) {
    (void) level;
    (void) text;
    (void) user_data;
}

static bool mm_abort_callback(void * data) {
    auto * e = static_cast<mm_engine *>(data);
    return e != nullptr && e->cancel.load(std::memory_order_relaxed);
}

// ---------------------------------------------------------------------------
// Backend / version
// ---------------------------------------------------------------------------

MM_API void mm_backend_init() {
    llama_log_set(mm_log_callback, nullptr);
    llama_backend_init();
}

MM_API void mm_backend_free() {
    llama_backend_free();
}

MM_API const char * mm_version() {
    return llama_version();
}

MM_API int32_t mm_gpu_offload_supported() {
    return llama_supports_gpu_offload() ? 1 : 0;
}

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

// load_mode: 0 = read into RAM, 1 = mmap (recommended), 2 = mlock, 3 = mmap + mlock
MM_API mm_model * mm_model_load(const char * path, int32_t n_gpu_layers, int32_t load_mode, char * err, int32_t err_len) {
    if (path == nullptr || path[0] == '\0') {
        mm_set_error(err, err_len, "Model path is empty");
        return nullptr;
    }

    llama_model_params params = llama_model_default_params();
    params.n_gpu_layers = n_gpu_layers;
    switch (load_mode) {
        case 1: params.load_mode = LLAMA_LOAD_MODE_MMAP; break;
        case 2: params.load_mode = LLAMA_LOAD_MODE_MLOCK; break;
        case 3: params.load_mode = LLAMA_LOAD_MODE_MMAP_MLOCK; break;
        default: params.load_mode = LLAMA_LOAD_MODE_NONE; break;
    }

    llama_model * raw = llama_model_load_from_file(path, params);
    if (raw == nullptr) {
        mm_set_error(err, err_len, "Could not load GGUF model (unsupported architecture, corrupt file, or not enough memory)");
        return nullptr;
    }

    auto * m = new mm_model();
    m->model = raw;
    m->vocab = llama_model_get_vocab(raw);
    m->n_ctx_train = llama_model_n_ctx_train(raw);
    m->n_params = static_cast<int64_t>(llama_model_n_params(raw));
    m->model_size = static_cast<int64_t>(llama_model_size(raw));
    m->n_embd = llama_model_n_embd(raw);
    m->n_layer = llama_model_n_layer(raw);
    m->n_head = llama_model_n_head(raw);
    m->n_head_kv = llama_model_n_head_kv(raw);
    m->n_vocab = llama_vocab_n_tokens(m->vocab);

    char desc[512];
    std::memset(desc, 0, sizeof(desc));
    if (llama_model_desc(raw, desc, sizeof(desc)) > 0) {
        m->desc = desc;
    }
    const char * tmpl = llama_model_chat_template(raw, nullptr);
    if (tmpl != nullptr) {
        m->chat_template = tmpl;
    }
    return m;
}

MM_API void mm_model_free(mm_model * m) {
    if (m == nullptr) {
        return;
    }
    if (m->model != nullptr) {
        llama_model_free(m->model);
    }
    delete m;
}

MM_API const char * mm_model_desc(const mm_model * m) { return m != nullptr ? m->desc.c_str() : ""; }
MM_API const char * mm_model_chat_template(const mm_model * m) { return m != nullptr ? m->chat_template.c_str() : ""; }
MM_API int32_t mm_model_n_ctx_train(const mm_model * m) { return m != nullptr ? m->n_ctx_train : 0; }
MM_API int64_t mm_model_n_params(const mm_model * m) { return m != nullptr ? m->n_params : 0; }
MM_API int64_t mm_model_size(const mm_model * m) { return m != nullptr ? m->model_size : 0; }
MM_API int32_t mm_model_n_embd(const mm_model * m) { return m != nullptr ? m->n_embd : 0; }
MM_API int32_t mm_model_n_layer(const mm_model * m) { return m != nullptr ? m->n_layer : 0; }
MM_API int32_t mm_model_n_head(const mm_model * m) { return m != nullptr ? m->n_head : 0; }
MM_API int32_t mm_model_n_head_kv(const mm_model * m) { return m != nullptr ? m->n_head_kv : 0; }
MM_API int32_t mm_model_n_vocab(const mm_model * m) { return m != nullptr ? m->n_vocab : 0; }

// ---------------------------------------------------------------------------
// Engine (context + batch + cancellation)
// ---------------------------------------------------------------------------

// flash_attn: -1 = auto, 0 = disabled, 1 = enabled.
MM_API mm_engine * mm_engine_create(mm_model * m, int32_t n_ctx, int32_t n_batch, int32_t n_threads,
                                    int32_t n_threads_batch, int32_t flash_attn, char * err, int32_t err_len) {
    if (m == nullptr || m->model == nullptr) {
        mm_set_error(err, err_len, "Model is not loaded");
        return nullptr;
    }
    if (n_ctx < 64) {
        n_ctx = 64;
    }
    if (n_batch < 32) {
        n_batch = 32;
    }
    if (n_batch > n_ctx) {
        n_batch = n_ctx;
    }
    if (n_threads < 1) {
        n_threads = 1;
    }
    if (n_threads_batch < 1) {
        n_threads_batch = n_threads;
    }

    llama_context_params cp = llama_context_default_params();
    cp.n_ctx = static_cast<uint32_t>(n_ctx);
    cp.n_batch = static_cast<uint32_t>(n_batch);
    cp.n_ubatch = static_cast<uint32_t>(n_batch);
    cp.n_seq_max = 1;
    cp.n_threads = n_threads;
    cp.n_threads_batch = n_threads_batch;
    cp.no_perf = true;
    if (flash_attn < 0) {
        cp.flash_attn_type = LLAMA_FLASH_ATTN_TYPE_AUTO;
    } else if (flash_attn == 0) {
        cp.flash_attn_type = LLAMA_FLASH_ATTN_TYPE_DISABLED;
    } else {
        cp.flash_attn_type = LLAMA_FLASH_ATTN_TYPE_ENABLED;
    }

    llama_context * ctx = llama_init_from_model(m->model, cp);
    if (ctx == nullptr) {
        mm_set_error(err, err_len, "Could not create inference context (not enough memory for this context size)");
        return nullptr;
    }

    auto * e = new mm_engine();
    e->m = m;
    e->ctx = ctx;
    e->n_ctx = static_cast<int32_t>(llama_n_ctx(ctx));
    e->n_batch = n_batch;
    e->n_threads = n_threads;
    e->n_threads_batch = n_threads_batch;
    e->batch = llama_batch_ext_init(ctx);
    llama_set_abort_callback(ctx, mm_abort_callback, e);

    if (e->batch == nullptr) {
        llama_free(ctx);
        delete e;
        mm_set_error(err, err_len, "Could not allocate decode batch");
        return nullptr;
    }
    return e;
}

MM_API void mm_engine_free(mm_engine * e) {
    if (e == nullptr) {
        return;
    }
    if (e->batch != nullptr) {
        llama_batch_ext_free(e->batch);
    }
    if (e->ctx != nullptr) {
        llama_free(e->ctx);
    }
    delete e;
}

MM_API int32_t mm_engine_n_ctx(const mm_engine * e) { return e != nullptr ? e->n_ctx : 0; }
MM_API int32_t mm_engine_n_batch(const mm_engine * e) { return e != nullptr ? e->n_batch : 0; }
MM_API int32_t mm_engine_is_busy(const mm_engine * e) { return e != nullptr && e->busy.load() ? 1 : 0; }

// Thread-safe: may be called from another thread/isolate while mm_generate runs.
MM_API void mm_cancel(mm_engine * e) {
    if (e != nullptr) {
        e->cancel.store(true, std::memory_order_relaxed);
    }
}

// ---------------------------------------------------------------------------
// Chat formatting + tokenization
// ---------------------------------------------------------------------------

static bool mm_format_chat(const mm_model * m, const char * tmpl_override, const char * const * roles,
                           const char * const * contents, int32_t n_msgs, bool add_assoc, std::string & out) {
    std::vector<llama_chat_message> msgs(static_cast<size_t>(n_msgs));
    for (int32_t i = 0; i < n_msgs; ++i) {
        msgs[static_cast<size_t>(i)].role = roles[i] != nullptr ? roles[i] : "user";
        msgs[static_cast<size_t>(i)].content = contents[i] != nullptr ? contents[i] : "";
    }

    const char * candidates[3] = { nullptr, nullptr, "chatml" };
    int n_candidates = 0;
    if (tmpl_override != nullptr && tmpl_override[0] != '\0') {
        candidates[n_candidates++] = tmpl_override;
    } else if (!m->chat_template.empty()) {
        candidates[n_candidates++] = m->chat_template.c_str();
        candidates[n_candidates++] = "chatml";
    }
    if (n_candidates == 0) {
        candidates[n_candidates++] = "chatml";
    }
    // Always keep chatml as the last fallback.
    candidates[n_candidates++] = "chatml";

    for (int c = 0; c < n_candidates; ++c) {
        int32_t needed = llama_chat_apply_template(candidates[c], msgs.data(), msgs.size(), add_assoc, nullptr, 0);
        if (needed <= 0) {
            continue;
        }
        std::string buf(static_cast<size_t>(needed) + 1, '\0');
        int32_t written = llama_chat_apply_template(candidates[c], msgs.data(), msgs.size(), add_assoc, buf.data(), needed);
        if (written <= 0) {
            continue;
        }
        if (written > needed) {
            buf.assign(static_cast<size_t>(written) + 1, '\0');
            written = llama_chat_apply_template(candidates[c], msgs.data(), msgs.size(), add_assoc, buf.data(), written);
            if (written <= 0) {
                continue;
            }
        }
        buf.resize(static_cast<size_t>(written));
        out = std::move(buf);
        return true;
    }
    return false;
}

// Formats the chat with the model template (or ChatML fallback) and tokenizes it.
// Returns:
//   > 0  number of tokens written to out_tokens
//   -N   buffer too small or out_tokens was null; N tokens are required
//   -1   error (see err)
MM_API int32_t mm_tokenize_chat(const mm_model * m, const char * tmpl_override, int32_t add_assoc,
                                const char * const * roles, const char * const * contents, int32_t n_msgs,
                                int32_t * out_tokens, int32_t max_tokens, char * err, int32_t err_len) {
    if (m == nullptr || m->model == nullptr || m->vocab == nullptr) {
        mm_set_error(err, err_len, "Model is not loaded");
        return -1;
    }
    if (n_msgs < 0 || (n_msgs > 0 && (roles == nullptr || contents == nullptr))) {
        mm_set_error(err, err_len, "Invalid chat messages");
        return -1;
    }

    std::string text;
    if (!mm_format_chat(m, tmpl_override, roles, contents, n_msgs, add_assoc != 0, text)) {
        mm_set_error(err, err_len, "Could not apply a chat template for this model");
        return -1;
    }

    // Tokenize without forcing add_special so we control BOS exactly across all
    // chat templates (Gemma 2/3 and Llama 3.2 templates omit BOS strings, while
    // ChatML sets add_bos=false in the GGUF metadata).
    const llama_token bos = llama_vocab_bos(m->vocab);
    const bool want_bos = llama_vocab_get_add_bos(m->vocab) && bos != LLAMA_TOKEN_NULL;
    int32_t raw_needed = llama_tokenize(m->vocab, text.data(), static_cast<int32_t>(text.size()), nullptr, 0, false, true);
    if (raw_needed == 0) {
        return 0;
    }
    if (raw_needed < 0) {
        raw_needed = -raw_needed;
    }
    if (raw_needed <= 0) {
        mm_set_error(err, err_len, "Tokenization returned no tokens");
        return -1;
    }
    const int32_t needed = raw_needed + (want_bos ? 1 : 0);
    if (out_tokens == nullptr || max_tokens < needed) {
        return -needed;
    }
    int32_t n = llama_tokenize(m->vocab, text.data(), static_cast<int32_t>(text.size()), out_tokens, max_tokens, false, true);
    if (n < 0) {
        return n - (want_bos ? 1 : 0);
    }
    if (want_bos && (n == 0 || out_tokens[0] != bos)) {
        if (n + 1 > max_tokens) {
            return -(n + 1);
        }
        std::memmove(out_tokens + 1, out_tokens, static_cast<size_t>(n) * sizeof(int32_t));
        out_tokens[0] = bos;
        n += 1;
    }
    return n;
}

// Counts tokens for a raw text without writing them. Returns token count or -1 on error.
MM_API int32_t mm_token_count(const mm_model * m, const char * text, int32_t add_special) {
    if (m == nullptr || m->vocab == nullptr || text == nullptr) {
        return -1;
    }
    int32_t n = llama_tokenize(m->vocab, text, static_cast<int32_t>(std::strlen(text)), nullptr, 0, add_special != 0, true);
    return n < 0 ? -n : n;
}

// ---------------------------------------------------------------------------
// Generation
// ---------------------------------------------------------------------------
//
// Return codes:
//   0 : end-of-generation token sampled
//   1 : stopped (mm_cancel, callback returned 0, or decode aborted)
//   2 : max_tokens reached or context window exhausted
//  -1 : engine busy (another generation is running)
//  -2 : invalid input (empty prompt / prompt does not fit in context)
//  -3 : decode failed (out of memory or invalid state)
//  -4 : sampler setup failed

MM_API int32_t mm_generate(mm_engine * e,
                           const int32_t * prompt_tokens, int32_t n_prompt,
                           int32_t max_tokens,
                           float temperature, float top_p, int32_t top_k, float min_p,
                           float repeat_penalty, int32_t repeat_last_n, int32_t seed,
                           mm_piece_callback callback, void * user_data,
                           int32_t * out_prompt_tokens, int32_t * out_generated_tokens,
                           char * err, int32_t err_len) {
    if (e == nullptr || e->ctx == nullptr || e->m == nullptr) {
        mm_set_error(err, err_len, "Engine is not initialized");
        return -2;
    }
    if (out_prompt_tokens != nullptr) { *out_prompt_tokens = 0; }
    if (out_generated_tokens != nullptr) { *out_generated_tokens = 0; }

    bool expected = false;
    if (!e->busy.compare_exchange_strong(expected, true)) {
        mm_set_error(err, err_len, "An inference is already running on this engine");
        return -1;
    }

    e->cancel.store(false, std::memory_order_relaxed);
    int32_t rc = 0;
    int32_t generated = 0;
    llama_sampler * smpl = nullptr;

    auto finish = [&](int32_t code, const char * msg) {
        rc = code;
        if (msg != nullptr) {
            mm_set_error(err, err_len, msg);
        }
        if (out_prompt_tokens != nullptr) { *out_prompt_tokens = std::min(n_prompt, e->n_ctx); }
        if (out_generated_tokens != nullptr) { *out_generated_tokens = generated; }
        if (smpl != nullptr) { llama_sampler_free(smpl); }
        e->busy.store(false);
        return rc;
    };

    if (prompt_tokens == nullptr || n_prompt <= 0) {
        return finish(-2, "Prompt is empty");
    }
    if (n_prompt >= e->n_ctx) {
        return finish(-2, "Prompt is longer than the configured context window");
    }
    if (max_tokens <= 0) {
        return finish(2, nullptr);
    }

    llama_memory_t mem = llama_get_memory(e->ctx);
    int32_t n_past = 0;
    const int32_t cached_len = static_cast<int32_t>(e->cached_tokens.size());
    int32_t lcp = 0;
    const int32_t max_lcp = std::min(cached_len, n_prompt);
    while (lcp < max_lcp && e->cached_tokens[static_cast<size_t>(lcp)] == prompt_tokens[lcp]) {
        lcp += 1;
    }
    // Always re-evaluate at least the final prompt token so logits exist.
    if (lcp == n_prompt && lcp > 0) {
        lcp -= 1;
    }
    if (lcp > 0 && mem != nullptr) {
        if (lcp < cached_len) {
            if (llama_memory_seq_rm(mem, 0, lcp, -1)) {
                n_past = lcp;
                e->cached_tokens.resize(static_cast<size_t>(lcp));
            } else {
                llama_memory_clear(mem, true);
                e->cached_tokens.clear();
            }
        } else {
            n_past = lcp;
        }
    } else {
        if (mem != nullptr) {
            llama_memory_clear(mem, true);
        }
        e->cached_tokens.clear();
    }

    // Sampler chain: penalties -> top_k -> top_p -> min_p -> temperature -> dist/greedy.
    llama_sampler_chain_params sp = llama_sampler_chain_default_params();
    sp.no_perf = true;
    smpl = llama_sampler_chain_init(sp);
    if (smpl == nullptr) {
        return finish(-4, "Could not create sampler");
    }
    if (repeat_penalty > 0.0f && repeat_penalty != 1.0f && repeat_last_n > 0) {
        llama_sampler_chain_add(smpl, llama_sampler_init_penalties(e->m->n_vocab, repeat_last_n, repeat_penalty, 0.0f, 0.0f));
    }
    if (top_k > 0) {
        llama_sampler_chain_add(smpl, llama_sampler_init_top_k(top_k));
    }
    if (top_p > 0.0f && top_p < 1.0f) {
        llama_sampler_chain_add(smpl, llama_sampler_init_top_p(top_p, 1));
    }
    if (min_p > 0.0f) {
        llama_sampler_chain_add(smpl, llama_sampler_init_min_p(min_p, 1));
    }
    if (temperature <= 0.0f) {
        llama_sampler_chain_add(smpl, llama_sampler_init_greedy());
    } else {
        llama_sampler_chain_add(smpl, llama_sampler_init_temp(temperature));
        llama_sampler_chain_add(smpl, llama_sampler_init_dist(static_cast<uint32_t>(seed)));
    }

    // Prefill uncached prompt suffix in chunks of n_batch tokens.
    while (n_past < n_prompt) {
        if (e->cancel.load(std::memory_order_relaxed)) {
            e->cached_tokens.clear();
            return finish(1, nullptr);
        }
        const int32_t chunk = std::min(e->n_batch, n_prompt - n_past);
        llama_batch_ext_clear(e->batch);
        for (int32_t i = 0; i < chunk; ++i) {
            const int32_t pos_value = n_past + i;
            const int32_t idx = llama_batch_ext_add_token(e->batch, 0, prompt_tokens[pos_value]);
            if (idx < 0) {
                e->cached_tokens.clear();
                return finish(-3, "Could not build decode batch");
            }
            // First lane is the text position; the remaining lanes are for M-RoPE models.
            const llama_pos pos[4] = { pos_value, pos_value, pos_value, 0 };
            llama_batch_ext_set_pos(e->batch, idx, pos);
            llama_batch_ext_set_output_logits(e->batch, idx, pos_value == n_prompt - 1);
        }
        const int32_t r = llama_process(e->ctx, LLAMA_PROCESS_TYPE_DECODE, e->batch);
        if (r != 0) {
            e->cached_tokens.clear();
            if (r == 2 || e->cancel.load(std::memory_order_relaxed)) {
                return finish(1, nullptr);
            }
            return finish(-3, r == 1 ? "Context window is full while reading the prompt" : "Model evaluation failed (out of memory or incompatible model)");
        }
        for (int32_t i = 0; i < chunk; ++i) {
            e->cached_tokens.push_back(prompt_tokens[n_past + i]);
        }
        n_past += chunk;
    }

    const llama_vocab * vocab = e->m->vocab;
    const int32_t max_new = std::min(max_tokens, e->n_ctx - n_prompt);

    std::vector<uint8_t> piece_buf(512);
    for (int32_t i = 0; i < max_new; ++i) {
        if (e->cancel.load(std::memory_order_relaxed)) {
            return finish(1, nullptr);
        }

        const llama_token token = llama_sampler_sample(smpl, e->ctx, -1);
        if (llama_vocab_is_eog(vocab, token)) {
            return finish(0, nullptr);
        }

        int32_t n_piece = llama_token_to_piece(vocab, token, reinterpret_cast<char *>(piece_buf.data()), static_cast<int32_t>(piece_buf.size()), 0, false);
        if (n_piece < 0) {
            piece_buf.resize(static_cast<size_t>(-n_piece) + 1);
            n_piece = llama_token_to_piece(vocab, token, reinterpret_cast<char *>(piece_buf.data()), static_cast<int32_t>(piece_buf.size()), 0, false);
            if (n_piece < 0) {
                n_piece = 0;
            }
        }
        generated += 1;
        if (n_piece > 0 && callback != nullptr) {
            const int32_t keep_going = callback(piece_buf.data(), n_piece, static_cast<int32_t>(token), user_data);
            if (keep_going == 0) {
                return finish(1, nullptr);
            }
        }
        if (e->cancel.load(std::memory_order_relaxed)) {
            return finish(1, nullptr);
        }

        if (i + 1 >= max_new) {
            break;
        }

        // Feed the sampled token back for the next step.
        llama_batch_ext_clear(e->batch);
        const int32_t idx = llama_batch_ext_add_token(e->batch, 0, token);
        if (idx < 0) {
            return finish(-3, "Could not build decode batch");
        }
        const llama_pos pos[4] = { n_past, n_past, n_past, 0 };
        llama_batch_ext_set_pos(e->batch, idx, pos);
        llama_batch_ext_set_output_logits(e->batch, idx, true);
        const int32_t r = llama_process(e->ctx, LLAMA_PROCESS_TYPE_DECODE, e->batch);
        if (r != 0) {
            e->cached_tokens.clear();
            if (r == 2 || e->cancel.load(std::memory_order_relaxed)) {
                return finish(1, nullptr);
            }
            return finish(-3, r == 1 ? "Context window is full" : "Model evaluation failed (out of memory or incompatible model)");
        }
        e->cached_tokens.push_back(token);
        n_past += 1;
    }

    return finish(2, nullptr);
}
