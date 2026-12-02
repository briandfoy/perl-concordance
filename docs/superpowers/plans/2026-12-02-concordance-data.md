# Concordance Data File Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create `files.yml` holding the first batch of 43 Perl
file-name entries described in the design.

**Architecture:** One hand-edited YAML file at the project root. A
throwaway checker script lives in the session scratchpad (not in the
project, since a validation script is a v1 non-goal) and is used as
the test for each task.

**Tech Stack:** YAML 1.2, Perl 5, YAML::PP (checker only).

**Spec:** `docs/design.md`

## Global Constraints

- One file: `files.yml` at the project root, a top-level list.
- Entries sorted by `lc name` (Perl `sort { lc $a cmp lc $b }`).
- `name` is exact; directories end in `/`, nothing else does.
- `origin` is one of `hand-written`, `generated`, `either`.
- `vcs` is one of `tracked`, `ignored`, `varies`; `varies` needs `notes`.
- `summary` is one or two sentences.
- `made_by` is required when `origin` is `generated` or `either`; each
  item is a mapping with required `tool`, optional `file`, `command`,
  `docs`.
- `read_by` and `related` are optional lists of strings; every
  `related` value must be some entry's `name`.
- Describe each name's meaning in a Perl context; never claim common
  names (`Makefile`, `Changes`, `README`, `LICENSE`) as Perl-only.
- Docs links: prefer `https://metacpan.org/pod/<Module>` or
  `https://metacpan.org/dist/<Dist>`.
- No git commits (not a repo; the user's rules forbid committing).

## Review Focus

1. YAML type coercion: names or values such as `t/`, `.build/`,
   `Build`, or summaries containing `: ` must load as plain strings.
   The checker asserts every leaf scalar is a defined, non-ref string.
2. Dangling `related` names: a `related` value with no matching entry.
   The checker fails on it.
3. Duplicate `name`s. The checker fails on it.
4. Trailing-slash mistakes (`blib` vs `blib/`). The checker fails when
   a name in the design's directory list lacks `/` or a non-directory
   has one.
5. Made-up facts: a `made_by` tool or command that does not actually
   produce the file. Each task's review step checks every `made_by`
   against the tool's documentation; when unsure about `vcs`, use
   `varies` and explain in `notes` instead of guessing.

---

### Task 1: Checker and author-written entries

**Files:**
- Create: `$SCRATCH/check-concordance.pl` (session scratchpad)
- Create: `files.yml`

**Interfaces:**
- Produces: `perl $SCRATCH/check-concordance.pl files.yml
  [EXPECTED_NAME ...]`. It exits 0 and prints `ok N entries` when all
  rules pass and every EXPECTED_NAME is present. Otherwise it prints
  one line per failure and exits 1.

- [ ] **Step 1: Confirm YAML::PP is installed**

Run: `perl -MYAML::PP -e 'print "$YAML::PP::VERSION\n"'`
Expected: a version number. If it is missing, stop and ask the user
how they want it installed.

- [ ] **Step 2: Write the checker**

It loads the file with `YAML::PP->new(schema => ['Core'])->load_file`
and enforces every Global Constraints rule plus Review Focus items 1–4.
Directory names for rule 4 are: `lib/ t/ xt/ bin/ script/ inc/ _build/
blib/ local/ .build/ cover_db/ nytprof/`.

- [ ] **Step 3: Run it against a missing file to see it fail**

Run: `perl $SCRATCH/check-concordance.pl files.yml Makefile.PL`
Expected: exit 1 with a "cannot read" failure.

- [ ] **Step 4: Write the 21 author-written entries**

`Makefile.PL`, `Build.PL`, `cpanfile`, `dist.ini`, `weaver.ini`,
`minil.toml`, `MANIFEST.SKIP`, `Changes`, `README`, `README.pod`,
`LICENSE`, `typemap`, `.perltidyrc`, `.perlcriticrc`, `.proverc`,
`lib/`, `t/`, `xt/`, `bin/`, `script/`, `inc/`. All of them are
`origin: hand-written` except `inc/`, which is `generated` (by
Module::Install during `perl Makefile.PL` on the author's machine) and
`vcs: varies`. Start the file with a comment block that names the
design doc and lists the fields.

- [ ] **Step 5: Run the checker with all 21 names**

Expected: `ok 21 entries`, exit 0.

- [ ] **Step 6: Fact review**

Check each `made_by` and `read_by` against the tool's MetaCPAN docs.

### Task 2: "Either" entries

**Files:** Modify `files.yml`

- [ ] **Step 1: Run the checker with `MANIFEST META.json META.yml` added
  to the expected names.** Expected: FAIL, three missing names.
- [ ] **Step 2: Add the three entries** in sorted position. Each one is
  `origin: either` with `vcs: varies`. `made_by` covers `make manifest`
  / `make distmeta` (ExtUtils::MakeMaker), `./Build manifest` /
  `./Build distmeta` (Module::Build), and Dist::Zilla, which generates
  them at build time.
- [ ] **Step 3: Run the checker.** Expected: `ok 24 entries`.
- [ ] **Step 4: Fact review** as in Task 1.

### Task 3: Generated entries

**Files:** Modify `files.yml`

- [ ] **Step 1: Run the checker with the 19 generated names added.**
  Expected: FAIL, 19 missing names.
- [ ] **Step 2: Add the entries** in sorted position: `Makefile`,
  `Makefile.old`, `Build`, `_build/`, `MYMETA.json`, `MYMETA.yml`,
  `blib/`, `pm_to_blib`, `MANIFEST.bak`, `SIGNATURE`, `ppport.h`,
  `cpanfile.snapshot`, `local/`, `.build/`, `cover_db/`, `nytprof.out`,
  `nytprof/`, `.packlist`, `perllocal.pod`. For `Makefile`, `made_by`
  links to `Makefile.PL`, and the related chains run both ways
  (`Makefile` ↔ `Makefile.PL`, `Build` ↔ `Build.PL`, `MYMETA.*` ↔
  `META.*`).
- [ ] **Step 3: Run the checker.** Expected: `ok 43 entries`.
- [ ] **Step 4: Fact review** as in Task 1. Pay particular attention to
  `vcs`. `ppport.h` and `cpanfile.snapshot` are commonly tracked;
  `.packlist` and `perllocal.pod` live in the install tree, not in a
  distribution, so say so in `notes`.
