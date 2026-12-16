---
name: standards
description: >-
  Quick reference of published standards and widely observed practices to cite as the basis for
  engineering judgement: requirements writing (ISO/IEC/IEEE 29148, INCOSE GtWR, NASA SE Handbook,
  EARS), assurance and verification (DO-178C, DO-330, ARP4754B/4761A, NPR 7150.2, ECSS, IEEE 1012),
  testing (29119, MC/DC, fuzzing), partitioning and architecture (ARINC 653, C4, ADRs, OpenAPI), coding
  standards (JSF AV C++, JPL, Power of 10, MISRA), supply chain and release (SLSA, in-toto, Sigstore,
  SBOM, VEX, OCI, SemVer, Conventional Commits, ISO 8601). Load before writing or judging a
  requirement, a test or test design, an architecture or design decision, a coding rule, a gate or a
  process rule.
---

# Standards quick reference

What each standard is for, so a judgement can cite it by name and clause. Which standards a repo
follows, and how far, is that repo's own statement (its requirements README, CONTRIBUTING, ADRs); this
file never records it. Where a standard applies and a repo does not follow it, propose adopting it: a
repo's gap is never a reason to skip a standard. Claim conformance only where it has been shown.

## Requirements
- **ISO/IEC/IEEE 29148:2018** — characteristics of a requirement: necessary, appropriate, unambiguous,
  complete, singular, feasible, verifiable, correct, conforming; of a set: complete, consistent,
  feasible, comprehensible, able to be validated. *Complete* and *singular* mean an item's text stands
  alone and states one thing.
- **INCOSE *Guide to Writing Requirements*, v4 (INCOSE-TP-2010-006-04, 2023)** — rules for writing a
  requirement statement and set; rationale as an attribute; quality characteristics traced to rules.
- **NASA *Systems Engineering Handbook*, NASA/SP-2016-6105 Rev 2** — §4.2 technical requirements
  definition; Appendix C how to write a good requirement, rationale included; verification by test,
  analysis, inspection, demonstration.
- **EARS (Easy Approach to Requirements Syntax, Mavin et al.)** — templates for ubiquitous,
  event-driven, state-driven, unwanted-behaviour and optional-feature requirements.
- **ISO/IEC/IEEE 15288** — system life-cycle processes: where requirements, V&V and integration sit.

## Assurance and verification
- **RTCA DO-178C** — test case (conditions, inputs, expected results) distinct from test procedure;
  requirements-based testing with normal-range (6.4.2.1) and robustness (6.4.2.2) cases; requirements
  and structural coverage analysis (6.4.4); structural coverage by software level: A statement,
  decision and MC/DC; B statement and decision; C statement.
- **RTCA DO-330** — tool qualification: a tool whose output is trusted without review needs the
  assurance that review would have given. The lens for when a gate may replace a human check.
- **RTCA DO-331 / DO-332** — model-based development; object-oriented and related techniques.
- **SAE ARP4754B / ARP4761A (both 2023)** — system development assurance; safety assessment (FHA, FTA,
  FMEA) above software.
- **NASA NPR 7150.2 and NASA-STD-8739.8** — software engineering and assurance requirements (e.g.
  SWE-061 coding standards, SWE-135 static analysis, SWE-185 secure coding).
- **ECSS-E-ST-40C / ECSS-Q-ST-80C** — space software engineering and product assurance (e.g.
  E-ST-40C 5.8.3.5 run-time error analysis, Q-ST-80C 6.3.4 coding standards).
- **IEEE 1012** — verification and validation: integrity levels, independence.

## Testing
- **ISO/IEC/IEEE 29119 (Part 4: test techniques)** — equivalence partitioning, boundary value
  analysis, decision tables, state transition, MC/DC: named techniques for deriving cases.
- **MC/DC** — each condition in a decision shown to independently affect its outcome. Tooling: clang
  `-fcoverage-mcdc` with `llvm-cov show --show-mcdc` (LLVM 18+).
- **Fuzz testing** — coverage-guided input generation for parsers and boundaries (e.g. `go test
  -fuzz`, libFuzzer); a test tier, not a replacement for requirements-based cases.

## Partitioning and architecture
- **ARINC 653** — Part 1 APEX services, Part 3 conformity tests; space and time partitioning, the
  major frame and partition windows, sampling and queuing ports, health monitoring. The vocabulary for
  explaining flight-software structure; say where a framework (e.g. F´) differs.
- **C4 model (Simon Brown)** — context, container, component and code views in its notation.
- **Architecture Decision Records (Nygard; MADR)** — one decision per record with the alternatives it
  rejected.
- **OpenAPI** — machine-readable HTTP boundary contracts and code generation from them.

## Coding standards (C and C++)
- **JSF AV C++ (2005)** — safety-critical C++: no exceptions (AV 208), restricted multiple inheritance
  (AV 88), no C-style casts (AV 185).
- **JPL Institutional Coding Standard for C (2009)** — fixed allocation, assertions, bounded loops.
- **NASA "Power of 10" (Holzmann, 2006)** — ten checkable rules for critical code.
- **MISRA C:2023 / MISRA C++:2023** — rule sets most static analyzers can check.
- **OpenSSF Compiler Options Hardening Guide** — hardened compiler and linker flags.
- A framework's own coding rules (e.g. F´'s) sit beside these.

## Supply chain, release and process
- **SLSA v1** — build provenance levels and the provenance predicate.
- **in-toto attestations; Sigstore (cosign)** — signed statements about artifacts; keyless signing.
- **SBOM: SPDX, CycloneDX; VEX** — component inventory and exploitability statements for CVE triage.
- **OCI image spec annotations** (`org.opencontainers.image.*`) — standard image metadata.
- **OpenSSF Scorecard** — repository security practices.
- **Semantic Versioning; Conventional Commits; ISO 8601** — release numbering, commit and PR subjects,
  dates and times.
