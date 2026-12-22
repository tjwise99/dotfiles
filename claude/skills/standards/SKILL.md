---
name: standards
description: >-
  Quick reference of published standards and widely observed practices to cite, by name and clause,
  as the basis for engineering judgement: requirements, assurance and verification, testing,
  partitioning and architecture, interfaces, documentation, coding standards, quality assurance,
  supply chain and release. Load before writing or judging a requirement, a test or test design, an
  architecture or design decision, a document set, a coding rule, a gate, a process rule, a quality
  plan or a release.
---

# Standards quick reference

What each standard is for, so a judgement can cite it by name and clause. Which standards a repo
follows, and how far, is that repo's own statement (its requirements README, CONTRIBUTING, ADRs); this
file never records it. How to apply them is `~/.claude/CLAUDE.md` § Standards.

## Requirements
- **ISO/IEC/IEEE 29148:2018** — characteristics of a requirement (5.2.5): necessary, appropriate,
  unambiguous, complete, singular, feasible, verifiable, correct, conforming; of a set (5.2.6):
  complete, consistent, feasible, comprehensible, able to be validated. *Complete* and *singular* mean
  an item's text stands alone and states one thing.
- **INCOSE *Guide to Writing Requirements*, v4 (INCOSE-TP-2010-006-04, 2023)** — rules for writing a
  requirement statement and set; rationale as an attribute; quality characteristics traced to rules.
- **NASA *Systems Engineering Handbook*, NASA/SP-2016-6105 Rev 2** — §4.2 technical requirements
  definition; Appendix C how to write a good requirement, rationale included; §5.3 product
  verification by test, analysis, inspection, demonstration.
- **EARS (Easy Approach to Requirements Syntax, Mavin et al.)** — templates for ubiquitous,
  event-driven, state-driven, unwanted-behaviour and optional-feature requirements.
- **ISO/IEC/IEEE 15288:2023** — system life-cycle processes: where requirements, V&V and
  integration sit.

## Assurance and verification
- **RTCA DO-178C** — test case (Annex B: test inputs, execution conditions and expected results for a
  particular objective) distinct from test procedure (Annex B: instructions for the set-up and
  execution of a set of test cases and the evaluation of their results);
  requirements-based testing with normal-range (6.4.2.1) and robustness (6.4.2.2) cases; requirements
  and structural coverage analysis (6.4.4; requirements-based test coverage 6.4.4.1); structural coverage by software level: A statement,
  decision and MC/DC; B statement and decision; C statement (objectives in Table A-7).
- **RTCA DO-330; DO-178C §12.2** — tool qualification: a tool whose output is trusted without review
  needs the assurance that review would have given. The lens for when a gate may replace a human
  check. DO-178C §12.2.2 Table 12-1 sets the qualification level from software level and criterion:
  criterion 3, a tool that within its intended use could fail to detect an error; criterion 2, such a
  tool whose output also justifies eliminating or reducing other verification, or development that
  could affect the software; criterion 1, a tool whose output is part of the software.
- **RTCA DO-331 / DO-332** — model-based development; object-oriented and related techniques.
- **SAE ARP4754B / ARP4761A (both 2023)** — system development assurance; safety assessment (FHA, FTA,
  FMEA) above software.
- **NASA NPR 7150.2D and NASA-STD-8739.8B (2022)** — software engineering requirements and the
  software assurance and safety standard that SWE-022 invokes (e.g. SWE-061 coding standards, SWE-135
  static analysis, SWE-185 secure coding); 8739.8B Table 1 maps each SWE to its assurance task.
- **ECSS-E-ST-40C Rev.1 / ECSS-Q-ST-80C Rev.2 (both 2025)** — space software engineering and
  product assurance (e.g. E-ST-40C 5.8.3.5 verification of code, run-time errors and coding-standard
  conformity included; Q-ST-80C 5.2.3 audits, 5.2.5 software problems, 5.2.6 nonconformances, 5.2.7
  quality requirements and quality models, 6.3.4 coding standards with 6.3.4.3 the tools that check
  them identified before coding, clause 6 process assurance, clause 7 product quality assurance).
- **IEEE 1012-2016** — verification and validation: integrity levels, independence.

## Quality assurance
- **RTCA DO-178C §8 (Software quality assurance process)** — §8.1 objectives and Annex A Table A-9,
  five objectives as secondary sources give them: plans and standards developed, reviewed and
  consistent; processes comply with the plans; processes comply with the standards; transition
  criteria satisfied; conformity review conducted. §11.5 the software quality assurance plan. §8.3
  conformity review: what ships is what was planned, reviewed and baselined. §3.3 transition criteria
  between processes. §7.2.3 problem reporting, tracking and corrective action; §11.17 problem reports;
  §11.20 the accomplishment summary carries every open problem report with its justification. The
  lettered §8.1 list and Table A-9's per-level independence marks have not been read; cite the
  clause, not a letter.
- **IEEE 730-2014 (Software quality assurance processes)** — 5.3.1 establish the SQA processes;
  5.3.3 document SQA planning; 5.4 product assurance (products conform to requirements, plans to
  contracts and standards); 5.5 process assurance (processes and environments conform, and are
  adequate to produce conforming software); 5.3.6 independence: technical, managerial and financial,
  with authority to see a problem resolved. Superseded by IEEE 730-2026, whose clause numbers have
  not been read.
- **ISO/IEC/IEEE 12207:2017 §6.3.8; ISO/IEC/IEEE 15288:2023 §6.3.8** — the quality assurance process
  in the life-cycle process sets. 12207:2017 is listed as superseded by 12207-2026, whose clause
  numbers have not been read.
- **ISO/IEC 25010:2023 (SQuaRE product quality model)** — nine characteristics: functional
  suitability, performance efficiency, compatibility, interaction capability, reliability, security,
  maintainability, flexibility, safety (2023 adds safety; interaction capability replaces usability,
  flexibility replaces portability). The list of qualities a product could need, not a score.
- **IEEE 1028-2008 (Software reviews and audits)** — five types: management review, technical review,
  inspection, walk-through, audit; an audit is an independent evaluation of products and processes
  against regulations, standards, plans and procedures. Inactive-reserved since 2019 and still the
  usual citation for the review types.
- **ISO/IEC/IEEE 90003:2018** — guidance for applying ISO 9001:2015 to software; no requirements
  of its own.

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
  explaining flight-software structure; say where a framework differs from it.
- **C4 model (Simon Brown)** — context, container, component and code views in its notation.
- **Architecture Decision Records (Nygard; MADR)** — one decision per record with the alternatives it
  rejected.
- **Decision analysis: NASA *Systems Engineering Handbook*, NASA/SP-2016-6105 Rev 2, §6.8; ISO/IEC/IEEE
  15288:2023 §6.3.3 (Decision management process)** — when a decision warrants formal analysis, and
  its steps: criteria set before evaluating, the alternatives, the evaluation method (§6.8.1.2.3's
  list; qualitative evaluation and engineering judgement allowed, scaled to the decision), the
  evaluation, the selection with its rationale, and a report of all of it. The basis for judging a
  trade study and the record it leaves.
- **OpenAPI 3.1** — machine-readable HTTP boundary contracts and code generation from them.
- **JSON Schema 2020-12** — the schema dialect OpenAPI 3.1 uses; configuration and message validation.
- **RFC 9457 (obsoletes RFC 7807)** — problem details: a standard HTTP error body.

## Documentation
- **ISO/IEC/IEEE 15289:2019** — content of life-cycle information items: which information the
  15288:2015 and 12207:2017 processes produce, typed as description, plan, policy, procedure, record,
  report, request or specification. 5.1: an item may be split across documents, combined with others,
  or included by reference, so it frames which information must exist, never one file per item or one
  home per fact. 5.2: a conformance claim is made against tailored processes, and the organization or
  project documents its tailoring. The publisher previews show clauses 1–5.2; the full/tailored
  conformance types (5.3), the type contents (clauses 7, 9) and the process mappings (clause 8) are
  paywalled, so cite it as guidance unless the text has been read. Maps to the 2015 edition of 15288,
  not 2023.

## Coding standards (C and C++)
- **ISO/IEC 14882 (C++) and ISO/IEC 9899 (C)** — the language standards the rule sets below restrict.
- **JSF AV C++ (2005)** — safety-critical C++: no exceptions (AV 208), restricted multiple inheritance
  (AV 88), no C-style casts (AV 185).
- **JPL Institutional Coding Standard for C (2009)** — fixed allocation, assertions, bounded loops.
- **NASA "Power of 10" (Holzmann, 2006)** — ten checkable rules for critical code.
- **MISRA C:2023 / MISRA C++:2023** — rule sets most static analyzers can check.
- **OpenSSF Compiler Options Hardening Guide** — hardened compiler and linker flags.

## Supply chain, release and process
- **SLSA v1** — build provenance levels and the provenance predicate.
- **in-toto attestations (DSSE envelope); Sigstore (cosign)** — signed statements about artifacts;
  keyless signing.
- **SBOM: SPDX, CycloneDX; VEX** — component inventory and exploitability statements.
- **CVE, CPE (NVD) and CVSS v4.0** — vulnerability identifiers, product matching and severity.
- **OCI image spec annotations** (`org.opencontainers.image.*`) — standard image metadata.
- **OpenSSF Scorecard** — repository security practices.
- **Semantic Versioning; Conventional Commits; ISO 8601** — release numbering, commit and PR subjects,
  dates and times.
