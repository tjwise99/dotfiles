---
name: standards
description: >-
  Quick reference of the published standards and widely observed practices that ground engineering
  judgement here: requirements writing (ISO/IEC/IEEE 29148, INCOSE GtWR, NASA SE Handbook), software
  assurance and verification (DO-178C, DO-330, NPR 7150.2, ECSS), testing (29119, IEEE 1012, MC/DC),
  partitioning and architecture (ARINC 653, C4, ADRs), flight coding standards (JSF AV C++, JPL, Power
  of 10, MISRA), supply chain and process (SLSA, OpenSSF, SBOM, Conventional Commits, SemVer). Load
  before writing or judging a requirement, a test or test design, an architecture or design decision, a
  coding rule, a gate or a process rule, and whenever a choice could be settled by citing a standard.
---

# Standards quick reference

## How to use it
- **Ground every engineering judgement in a named standard or widely observed practice, and cite it
  by name and clause** (e.g. "DO-178C 6.4.2.2 robustness cases"). An agent's own preference is not a
  basis.
- **A repo's own adoption governs**: read its requirements README, CONTRIBUTING and ADRs first. A
  stricter project rule wins over this list.
- **Adopt a practice, never claim conformance.** Repos take a standard's practice (DO-178C's split of
  test case from procedure) without certifying to it; say "follows", never "compliant".
- **When nothing here settles it, research before inventing**: published standards, then widely
  observed industry practice, then existing tooling. Prefer adopting a tool that automates writing,
  checking or testing to the standard over a manual discipline or a hand-built checker; build only
  what no tool covers, and record the trade study as an ADR.
- Status: **adopted** (a repo follows it; where noted) or **reference** (cite for judgement, not
  adopted as a rule).

## Requirements
| Standard | Cite it for | Status |
|---|---|---|
| ISO/IEC/IEEE 29148:2018 | Characteristics of a requirement (necessary, appropriate, unambiguous, complete, singular, feasible, verifiable, correct, conforming) and of a set (complete, consistent, feasible, comprehensible, able to be validated). An item's text stands alone: complete and singular, naming no other item | adopted (WiseKiosk tree, wise-ci check-reqs) |
| INCOSE *Guide to Writing Requirements* v4 (INCOSE-TP-2010-006-04, 2023) | Rules for writing a requirement statement; one want per item, no resources named; rationale as an attribute | adopted |
| NASA *Systems Engineering Handbook*, NASA/SP-2016-6105 Rev 2, §4.2 and Appendix C | Rationale (why the requirement exists), decomposition, verification methods (test, analysis, inspection, demonstration) | adopted |
| EARS (Easy Approach to Requirements Syntax, Mavin et al.) | Sentence templates for event-, state- and unwanted-behaviour requirements | reference |
| ISO/IEC/IEEE 15288 | System life cycle processes; where requirements, V&V and integration sit | reference |

## Software assurance and verification
| Standard | Cite it for | Status |
|---|---|---|
| RTCA DO-178C | Test case (conditions, inputs, expected results) versus test procedure; requirements-based testing with normal-range (6.4.2.1) and robustness (6.4.2.2) cases; requirements and structural coverage analysis (6.4.4); coverage by level: A statement + decision + MC/DC, B statement + decision, C statement | adopted for the test-case split (WiseKiosk requirements README); its objectives guide gate design; not conformance |
| RTCA DO-330 | Tool qualification: when a tool's output is trusted without review, the tool needs the assurance the review would have given. Use it to judge whether a gate can replace a human check | reference |
| RTCA DO-331 / DO-332 | Model-based development; object-oriented techniques | reference |
| SAE ARP4754B (2023) / ARP4761A (2023) | System development assurance and safety assessment (FHA, FTA, FMEA) above software | reference |
| NASA NPR 7150.2 (SWE requirements) and NASA-STD-8739.8 | Software engineering and assurance obligations, e.g. SWE-061 coding standards, SWE-185 secure coding | adopted (WiseGncDesign ADR 0008) |
| ECSS-E-ST-40C / ECSS-Q-ST-80C | Space software engineering and product assurance, e.g. Q-ST-80C 6.3.4 coding standards, E-ST-40C 5.8.3.5 run-time error checks | adopted (WiseGncDesign ADR 0008) |
| IEEE 1012 | V&V planning and independence; integrity levels | reference |

## Testing
| Standard | Cite it for | Status |
|---|---|---|
| ISO/IEC/IEEE 29119 (Part 4: test techniques) | Equivalence partitioning, boundary value analysis, decision tables, state transition, MC/DC as named techniques for deriving cases | reference |
| DO-178C structural coverage | MC/DC where a decision's conditions each must be shown to affect the outcome | reference; tooling: clang `-fcoverage-mcdc` + `llvm-cov show --show-mcdc` (LLVM 18+, up to 6 conditions per decision by default) |

## Partitioning and architecture
| Standard | Cite it for | Status |
|---|---|---|
| ARINC 653 (Part 1 APEX services, Part 3 conformity) | Space and time partitioning, the major frame and partition windows, sampling and queuing ports, health monitoring. The vocabulary for explaining flight-software structure; say where a framework (F´) differs | reference (the user's mental model) |
| C4 model (Simon Brown) | Context, container, component views in its notation | adopted (LikeC4 in WiseKiosk) |
| Architecture Decision Records (Nygard; MADR) | One decision per record, with rejected alternatives | adopted |

## Coding standards (flight C/C++)
| Standard | Cite it for | Status |
|---|---|---|
| JSF AV C++ (2005) | C++ rules for safety-critical code (no exceptions, no multiple inheritance, casts) | adopted (WiseGncDesign ADR 0007) |
| JPL Institutional Coding Standard for C | Fixed allocation, assertions, bounded loops | adopted (WiseGncDesign ADR 0007) |
| NASA "Power of 10" (Holzmann) | Ten checkable rules for critical code | adopted (WiseGncDesign ADR 0007) |
| MISRA C++:2023 | Checked by CodeQL, not adopted as the standard | reference |
| OpenSSF Compiler Options Hardening Guide | Hardened compiler and linker flags | adopted (WiseGncDesign ADR 0007) |

## Supply chain and process
| Standard | Cite it for | Status |
|---|---|---|
| SLSA v1 | Build provenance and its attestation | adopted (WiseKiosk CI) |
| OpenSSF Scorecard and best practices | Repository security posture | reference |
| SBOM: SPDX, CycloneDX | Image and dependency inventory for CVE scanning | adopted (meta-wisekiosk ADR 0003) |
| Conventional Commits | PR titles (squash-merge subjects) | adopted (org PROCESS, PROC-009) |
| Semantic Versioning | Release tags `vX.Y.Z` | adopted (meta-wisekiosk) |

## Tooling that automates compliance
Doorstop (traceable requirements tree, review stamps), wise-ci `check-reqs` (29148 text rules,
links, verification attributes), sphinx-needs (requirements in docs), LikeC4 (C4 as code), CodeQL
(JSF/JPL/Power-of-10/MISRA queries), clang/llvm-cov (MC/DC), `sbom-cve-check` (SBOM CVE scan). Search
for an existing tool before writing a checker.
