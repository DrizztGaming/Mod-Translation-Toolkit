# v0.11.0-test — initial local LLM provider
Base: v0.10.26 (6cb58ad).

Implemented: OpenAI-compatible API provider, editable model ID and /models discovery, optional DPAPI-protected key, configurable timeout/temperature, test translation, JSON validation, protection of placeholders and glossary markers, existing translation workflow integration, stop-on-error and final checkpoint for RimWorld Mod.

Automated verification (PowerShell 7.5.4 on Linux):
- Entire main script parser: PASS
- Mock API tests: PASS (model listing, route, payload, timeout, Unicode content, placeholders, repeated and square placeholders, malformed/empty JSON, dropped/duplicated markers, incomplete response, invalid URLs)
- Settings XAML XML well-formedness and control-name uniqueness: PASS
- Windows PowerShell 5.1 / WPF runtime and actual LM Studio translation: NOT RUN (requires Windows and local model).
- First build translates one entry per request. Batch requests, adaptive splitting and a dedicated diagnostic log remain follow-up work.

## Windows smoke test
1. Extract to a separate directory and launch Mod Translation Toolkit.vbs.
2. Open Translation API, select OpenAI-compatible (LLM).
3. Start LM Studio, set endpoint http://localhost:1234/v1, load models, choose the exact model ID. Leave key empty if authentication is off.
4. Keep timeout 300 and temperature 0.2. Test translation. Expected nonempty Polish response retaining {0}.
5. Save. Load a small RimWorld mod, translate missing entries, verify translations and placeholder checks before building a separate mod.
6. Switch back to LibreTranslate to verify previous provider settings.

## Build test2 — Windows feedback (2026-12-05)
- Windows WPF startup and /models discovery: confirmed by user.
- Starry Ocean: HTTP 400 due to LM Studio model-load failure (KV cache allocation / paging file).
- Mistral Small: valid JSON enclosed by Markdown fences; previous parser rejected it.
- Fix: accept one complete Markdown JSON fence, reject surrounding prose, preserve all validation. HTTP errors include server detail where available.
- Regression test with exact Mistral response: PASS (PowerShell 7.5.4).

## Build test3 — batch translation
- User confirmed test2 on Windows: API sample PASS, Whereabouts 25/173 translated before glossary restoration error (26 processed, 1 error).
- RimWorld Mod and Game: configurable batches (1–50, default 5), per-entry IDs, contextual glossary preferences rather than glossary masking, exact glossary matches still bypass the LLM.
- Validation: reject missing/duplicate IDs, swapped markers, malformed responses; automatically split invalid batches, stop on transport failure or invalid singleton. Existing entries remain untouched.
- RimWorld Mod checkpoints after batches and when stopping; UI refresh and ETA between batches.
- Automated mocked batch, recursive splitting, prior single-entry and parser tests: PASS. Settings XML: PASS. Windows runtime and actual batch translation: pending user test.
- Other game profiles retain single-entry translation for now.

## Build test4 — background worker / skip invalid entries
- User reported test3 progress at least 90/173, then formatting validation error; application blocked while HTTP ran.
- RimWorld Mod/Game batch HTTP and validation now run in private PowerShell runspaces. A responsive progress window provides scrollable results and stop-after-request; main window disabled during the run to prevent changing source/settings.
- Adaptive split, one retry for invalid singleton, then skip/report and continue. Transport errors stop. Failed entries remain empty and may be retried later.
- Error CSV in settings folder includes key, source and error (including model response excerpt for malformed/validation failures, when available).
- Live coverage for Mod, progress/ETA minutes and seconds, existing Mod checkpoints.
- PASS: parser and previous LLM mock tests; adaptive split/retry/skip/stop/transport tests; real delayed HTTP mock server through private runspace; settings/progress XML.
- Windows WPF responsiveness and actual model: pending user test. Other game profiles and settings sample test still use synchronous single requests.

## Build test5 — bounded generation
- User observed Starry Ocean 12B at about 48 tokens/s generating over 2900 tokens, and 2/173 entries accepted after 3 requests.
- Dynamic max_tokens (128–8192); reject finish_reason length and split instead of saving incomplete output.
- Show split/retry reason, per-result progress bar updates, dark progress window and cancel-active-request control.
- PASS: PowerShell parser, mocked output limits and truncated completion rejection, adaptive split/retry events, cancelled response, delayed HTTP runspace and BeginStop completion.
- Windows WPF appearance, Windows PowerShell cancellation latency, and live LM Studio results remain to be tested. Server-side cancellation is not guaranteed.

## Build test6 — compatible response format
- Test5 user run: Mistral accepted 10/173 (9 translated, 1 unchanged), 3 errors before controlled stop; Starry Ocean 0/5, token limit repeatedly reached.
- Accept entries/text and legacy translations/translation with strict IDs and marker validation; align prompt with input, add mod name, filter contextual glossary to terms present in source.
- Mark identical results for review; reject unchanged phrases/placeholder-containing natural language. Stop after five consecutive rejected entries.
- Manual output cap or automatic cap with enlarged singleton retry after truncation, request timing, reported token totals and ETA.
- Automated parser, JSON variants, unchanged phrase, cap, adaptive and delayed HTTP tests: PASS. Windows/LM Studio verification pending.
