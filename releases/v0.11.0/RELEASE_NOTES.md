# Mod Translation Toolkit v0.11.0

A major performance and usability release for the RimWorld Mod workflow, with experimental local LLM support.

## Highlights
- Much faster full extraction: indexed language matching, optimized XML traversal, memoized inheritance and streamlined coverage calculations.
- Three scan modes: Deep Scan (default), Language First and Hybrid Scan.
- In-session cache of the most recent unchanged Def extraction, invalidated by XML content hashes.
- Cleaner translation workspace: primary actions, collapsible tools and publishing settings, wrapped text.
- Experimental OpenAI-compatible provider for LM Studio and Ollama, contextual batching, background LLM requests and response validation.
- Improved RimWorld placeholder protection.

## Benchmark
On a Ryzen 7 7800X3D Windows PC, The Dead Man's Switch retained all 6777 extracted entries (6696 translatable, 81 technical). Earlier development builds took approximately 12 minutes; test12, the basis of this release, recorded approximately 10 seconds for the first scan. The user reported the repeat scan was nearly instantaneous. Results vary by mod and hardware.

## Notes
Deep Scan remains the default and is recommended for maximum extraction. Hybrid consolidates matching keys across files. The scan itself is still synchronous, and the cache is in memory only. Local LLM support remains experimental; review generated translations and validate placeholders before publishing.

Windows user smoke testing covered the DMS scan and revised UI on test12. The final release changes version labels and documentation only; automated PowerShell/WPF tests could not be executed in the packaging environment.

## Installation
Download `ModTranslationToolkit-v0.11.0.zip`, extract it to a fresh folder, and launch `Mod Translation Toolkit.vbs`. Keep existing translation projects and configuration backed up.
