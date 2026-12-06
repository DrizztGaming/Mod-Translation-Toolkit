# v0.11.0-test7
- Language First checkbox: skips Defs and KeyBindingDef scans when source localization entries exist; falls back to normal scan if none are found.
- Direct XML child lookup and shared field set reduce deep scan overhead.
- Named and repeated placeholders and square-bracket references protected in provider and LLM paths.
- Grammar rule entries rejected by automatic translation instead of corrupting syntax; manual translation required.
- Empty provider responses rejected.
- Static XAML XML parsing and regex checks passed. Windows PowerShell/WPF runtime tests not run in this environment.
- Run tests/Placeholder.Tests.ps1, tests/Llm.Tests.ps1 and tests/LlmBackground.Tests.ps1 on Windows before release.
