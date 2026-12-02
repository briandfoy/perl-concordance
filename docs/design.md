# Perl file-name concordance: data file (v1)

Approved 2026-12-02.

## Why

Someone finds an unfamiliar file in a Perl distribution, checkout, or
build tree and wants to know what it is and what made it. This data
file is the single source of truth; a web page or command-line tool
may be built from it later.

## Goals, non-goals, anti-goals

- Goal: one hand-edited YAML file, one entry per exact file or
  directory name, saying what the file is, what made it, and whether
  it is usually kept in source control.
- Non-goals for now: no web page, no command-line tool, no validation
  script, no wildcard entries such as `*.xs`.
- Anti-goal: claiming common names such as `Makefile` or `Changes` as
  Perl-only. Each entry describes the name's meaning in a Perl context.

## Approaches considered

| Approach            | Trade-off                                            | Chosen |
|---------------------|------------------------------------------------------|--------|
| One YAML file       | comments and readable prose; needs YAML::PP to read  | yes    |
| One JSON file       | core JSON::PP; no comments, prose painful to write   | no     |
| One file per entry  | clean per-entry diffs; awkward names, many files     | no     |

## File

`files.yml` at the project root: a top-level list of entries,
sorted case-insensitively by `name`.

## Fields

| Field      | Required                  | Meaning                                                         |
|------------|---------------------------|-----------------------------------------------------------------|
| `name`     | yes                       | exact name; directories end in `/`                              |
| `origin`   | yes                       | `hand-written`, `generated`, or `either`                        |
| `vcs`      | yes                       | `tracked`, `ignored`, or `varies` (explain in `notes`)          |
| `summary`  | yes                       | one or two sentences                                            |
| `made_by`  | if `generated` or `either`| list of `{ file, tool, command, docs }`; only `tool` required   |
| `read_by`  | no                        | tools or modules that consume it                                |
| `related`  | no                        | other `name`s in this file                                      |
| `notes`    | no                        | free text: safe to delete? history? why `vcs` varies            |
| `location` | no                        | list of places it is found, e.g. `~/.cpan/`; omit for top level |

Example:

```yaml
- name: MYMETA.json
  origin: generated
  vcs: ignored
  summary: >-
    Build-time copy of META.json with prerequisites resolved for
    this machine.
  made_by:
    - file: Makefile.PL
      tool: ExtUtils::MakeMaker
      command: perl Makefile.PL
      docs: https://metacpan.org/pod/ExtUtils::MakeMaker
    - file: Build.PL
      tool: Module::Build
      command: perl Build.PL
      docs: https://metacpan.org/pod/Module::Build
  read_by: [cpan, cpanm, CPAN::Meta]
  related: [META.json, MYMETA.yml]
```

## First batch of names

- Author-written: `Makefile.PL`, `Build.PL`, `cpanfile`, `dist.ini`,
  `weaver.ini`, `minil.toml`, `MANIFEST.SKIP`, `Changes`, `README`,
  `README.pod`, `LICENSE`, `typemap`, `.perltidyrc`, `.perlcriticrc`,
  `.proverc`, `lib/`, `t/`, `xt/`, `bin/`, `script/`, `inc/`
- Either: `MANIFEST`, `META.json`, `META.yml`
- Generated: `Makefile`, `Makefile.old`, `Build`, `_build/`,
  `MYMETA.json`, `MYMETA.yml`, `blib/`, `pm_to_blib`, `MANIFEST.bak`,
  `SIGNATURE`, `ppport.h`, `cpanfile.snapshot`, `local/`, `.build/`,
  `cover_db/`, `nytprof.out`, `nytprof/`, `.packlist`, `perllocal.pod`

## Left to the builder

- Wording of each summary and note.
- Which docs links to use; prefer MetaCPAN pages for tools.
