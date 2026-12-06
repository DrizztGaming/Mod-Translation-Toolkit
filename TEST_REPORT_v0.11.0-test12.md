# Test12
- Test11 baseline (user DMS benchmark): 23.81s, 6777 entries.
- Memoizes inherited field lookups for identical type/parent/field, including misses, at the fresh top-level call only.
- In-memory last Def extraction cache, fingerprinted over active root paths, SHA256 XML contents, and initial entry identities. Deep (non-hybrid) path only; target translations and coverage always refreshed.
- Classifies technical entries once per language coverage refresh, skips empty language maps.
- Static XAML and package validation; runtime tests and Windows timing pending. Scan still synchronous.
