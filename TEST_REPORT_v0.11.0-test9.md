# MTT 0.11.0-test9
- Scan mode selector beside Translate/Edit in Installed Mods.
- Hybrid starts with source localization, supplements from Defs and KeyBindingDefs, deduplicates by canonical type and key across files.
- Known top-level fields skip inheritance resolution. Nested fields are still traversed.
- Deep Scan remains the default; Language First remains available.
- Scanning remains synchronous.
- Static XAML XML validation and git diff --check passed. PowerShell/WPF runtime unavailable in this environment; Windows test and timing pending. HybridScan.Tests.ps1 included for runtime validation.
