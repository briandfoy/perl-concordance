# Environment Languages and Perl Scan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give every `environment.yml` record a `language` list, add the
environment variables that bash, zsh, fish, csh, and tcsh read or set,
and add the variables that the code under `/usr/local/perls` reads.

**Architecture:** Agents only read files and write into one work
directory. They build a complete proposed file there. The main
session shows the user the diff, and copies the file into the project
only after the user approves it. Agents never edit project files.

**Tech Stack:** YAML 1.2; `grep`, `cut`, `sort`, `uniq`, `head`,
`diff`, and `echo` for scanning; the Read tool for man pages and
source.

**Spec:** this plan (the user's request of 2026-12-02), plus the
format of the existing `environment.yml` header comment.

## Global Constraints

- Work directory (`$WORK` below):
  `/private/tmp/claude-501/-Users-brian-Dev-perl-concordance/36c832eb-0d90-4789-963a-e0049c7fd271/scratchpad/envvars/`.
  Agents write only here. Nothing under the project directory changes
  until Task 6, which the main session runs after the user approves.
- Perl source tree: `/usr/local/perls/perl-*/` (67 perls, 5.8.9 to
  5.44.0). Each has `bin/`, `lib/<version>/`, and
  `lib/site_perl/<version>/`. The user's request said
  `/usr/local/lib/perls`, which does not exist.
- Shell sources: `/usr/share/man/man1/bash.1` (bash 3.2),
  `/usr/share/man/man1/zshparam.1`, `/usr/share/man/man1/tcsh.1`, and
  `/usr/share/man/man1/csh.1`. Fish is not installed, so fish entries
  come from the agent's knowledge of the fish documentation. So do
  bash variables added after bash 3.2.
- Tool sources: `/usr/share/man/man1/curl.1` (ENVIRONMENT section) and
  `/Library/Developer/CommandLineTools/usr/share/man/man1/git.1`
  (ENVIRONMENT VARIABLES section). wget is not installed, so wget
  entries come from the agent's knowledge of the GNU wget manual.
- `language` is a list. Each item is one of `perl`, `bash`, `zsh`,
  `fish`, `csh`, `tcsh`, `curl`, `wget`, `git`. It goes right after
  `name` in each record.
- Record field order: `name`, `language`, `summary`, `read_by`,
  `set_by`, `docs`, `related`, `notes`. Only `name`, `language`, and
  `summary` are required.
- `summary` is one or two sentences. The test in `xt/yaml-format.t`
  counts sentence ends as `[.!?]` followed by whitespace or the end
  of the string, so avoid `e.g.`, `i.e.`, and `etc.` followed by a
  space.
- Entries are sorted by `lc name`, as Perl's
  `sort { lc $a cmp lc $b }` does: `_` sorts before letters
  (`PERL_X` comes after `PERL5X` and before `PERLBREW`). Don't check
  the order with `sort -f`, which folds to uppercase and puts `_`
  after letters.
- Every `related` value must be the `name` of some entry in the file.
- `docs` is an `https://` URL. Prefer `https://perldoc.perl.org/...`
  for perl itself, `https://metacpan.org/pod/<Module>` for modules,
  `https://www.gnu.org/software/bash/manual/bash.html` for bash,
  `https://zsh.sourceforge.io/Doc/Release/Parameters.html` for zsh,
  `https://fishshell.com/docs/current/language.html` for fish,
  `https://www.tcsh.org/` for tcsh and csh,
  `https://curl.se/docs/manpage.html` for curl,
  `https://www.gnu.org/software/wget/manual/wget.html` for wget, and
  `https://git-scm.com/docs/git#_environment_variables` for git.
- Never guess what a variable does. If the source and its POD don't
  make the purpose clear, list the name in a skip file with the
  reason instead of drafting an entry.
- Use only whitelisted commands: `grep`, `cut`, `sort`, `uniq`, `head`,
  `tail`, `diff`, `echo`, `xargs`, `cat`. Each part of a pipeline
  must be one of these. Don't run `perl`, `sed`, `awk`, `tr`, `find`,
  or `ls`.
- Don't take initiative beyond the task. Don't edit project files, and
  don't commit (the project is not a git repository).

## Permissions to grant before running

To run without prompts, allow these in the session (for example in
`.claude/settings.local.json` under `permissions.allow`):

| Rule                                       | Why                               |
|--------------------------------------------|-----------------------------------|
| `Read(//usr/local/perls/**)`               | read Perl source and POD          |
| `Read(//usr/share/man/man1/**)`            | read shell and curl man pages     |
| `Read(//Library/Developer/CommandLineTools/usr/share/man/**)` | read git's man page |
| `Bash(grep:*)`                             | scan the perls tree               |
| `Bash(cut:*)`, `Bash(sort:*)`              | normalize and sort scan output    |
| `Bash(uniq:*)`, `Bash(head:*)`             | count and sample                  |
| `Bash(diff:*)`, `Bash(cat:*)`              | build and show the final diff     |
| `Write(//private/tmp/claude-501/**)`       | write into `$WORK`                |

Task 6 runs in the main session and needs the user's approval anyway.

## Review Focus

1. **Shell-only variables**: Variables a shell sets but doesn't export,
   such as `BASH_VERSION`, `RANDOM`, and `LINENO`, are not environment
   variables. Task 1 excludes them and lists them in
   `shell-skipped.txt`.
2. **Names shared by several shells or by perl**: Variables such as
   `PATH`, `HOME`, and `TERM` get one entry whose `language` lists
   every shell that documents them, plus `perl` when perl or a module
   reads them. Task 4 checks that no name appears twice.
3. **The same module in 67 perls**: One module scanned in every
   version must count once. Task 2 normalizes paths to the part below
   the version directory before counting.
4. **Dynamic names**: `$ENV{$name}`, `$ENV{"${p}_X"}`, and
   `@ENV{qw(...)}` aren't literal names. Task 2's pattern only matches
   a bare or quoted identifier between the braces.
5. **Lost existing entries**: The proposed file must keep every
   existing entry unchanged except for the added `language` line.
   Task 5 checks that the diff removes no lines.

---

### Task 1: Draft shell environment-variable entries

**Files:**
- Read: the four man pages listed in Global Constraints
- Create: `$WORK/shell.yml`, `$WORK/shell-skipped.txt`

**Interfaces:**
- Produces: `$WORK/shell.yml`, a YAML list of records in the field
  order above, sorted by `lc name`, with `language` drawn only from
  `bash`, `zsh`, `fish`, `csh`, `tcsh`, `curl`, `wget`, `git`.
  `$WORK/shell-names.txt`
  holds one name per line, the same order.

- [ ] **Step 1: Collect bash variables.** From `bash.1` (the PARAMETERS
  and Shell Variables sections), plus later bash variables you know
  from the GNU manual, keep a variable if bash reads it from its
  environment (`PATH`, `HOME`, `BASH_ENV`, `HISTFILE`, `PS1`, `IFS`,
  and so on) or exports it to children by default (`PWD`, `OLDPWD`,
  `SHLVL`, `_`). Leave out variables bash only sets internally
  (`BASH_VERSION`, `BASHPID`, `RANDOM`, `LINENO`, `PIPESTATUS`).
- [ ] **Step 2: Collect zsh variables** from `zshparam.1` (PARAMETERS
  USED BY THE SHELL and PARAMETERS SET BY THE SHELL), with the same
  rule.
- [ ] **Step 3: Collect tcsh and csh variables.** Take the ENVIRONMENT
  section of `tcsh.1`, and whatever `csh.1` documents as environment
  variables. Leave out lowercase shell variables such as `path`,
  `prompt`, and `home`.
- [ ] **Step 4: Collect fish variables** from your knowledge of fish's
  "Special variables" documentation, keeping only those fish reads
  from or exports to the environment (such as `PATH`, `CDPATH`,
  `SHLVL`, and `fish_pid`). Leave out universal variables such as
  `fish_user_paths`, which fish stores itself and doesn't export.
  Mention in each fish-only entry's `notes` that it comes from the
  fish documentation, not a local man page.
- [ ] **Step 4a: Collect curl, wget, and git variables.** Take every
  variable in curl's ENVIRONMENT section and git's ENVIRONMENT
  VARIABLES section, and the variables documented in the GNU wget
  manual (such as `WGETRC`, `http_proxy`, and `no_proxy`). Proxy
  variables appear in both lowercase and uppercase forms; each form
  the tool documents is its own entry.
- [ ] **Step 5: Write `$WORK/shell.yml`.** Write one entry per name,
  merging the shells and tools into `language`. `read_by` and `set_by`
  name the shells and tools. Use the `docs` link of the first item in
  `language` order bash, zsh, fish, tcsh, csh, git, curl, wget.
- [ ] **Step 6: Write `$WORK/shell-skipped.txt`** with one excluded name
  per line and a short reason.
- [ ] **Step 7: Check.** `grep -c '^- name:' $WORK/shell.yml` equals
  the number of lines in `$WORK/shell-names.txt`, and
  `sort $WORK/shell-names.txt | uniq -d` prints nothing.

### Task 2: Scan /usr/local/perls for literal environment variables

**Files:**
- Read: everything under `/usr/local/perls/` (text files only)
- Create: `$WORK/perl-hits-env.txt`, `$WORK/perl-hits-getenv.txt`,
  `$WORK/perl-names.txt`, `$WORK/perl-counts.txt`

**Interfaces:**
- Produces: `$WORK/perl-hits-env.txt` and `$WORK/perl-hits-getenv.txt`,
  with sorted, unique lines of `key:match`. `key` is the file path
  below the version directory (`Foo/Bar.pm`, `darwin-2level/Foo.pm`,
  or `bin/prove`), and `match` is the text grep matched, such as
  `$ENV{'HOME'}`. `$WORK/perl-counts.txt` is `uniq -c` output
  (`count NAME`), highest count first. The count is the number of
  distinct `key:match` lines, which is close to the number of
  distinct files. `$WORK/perl-names.txt` holds the names alone, one
  per line, sorted.

- [ ] **Step 1: Grep three subtrees separately**, so that the path
  depth is fixed in each: `lib/<ver>/` (drop the first seven path
  fields with `cut -d/ -f8-`), `lib/site_perl/<ver>/` (`-f9-`), and
  `bin/` (`-f6-`). Use `grep -rIoE`, which prints `path:match`, with
  these extended patterns, which match only literal names:
  - `\$ENV\{ *['"]?[A-Za-z_][A-Za-z0-9_]*['"]? *\}`
  - `getenv\( *"[A-Za-z_][A-Za-z0-9_]*"`

  Run each pattern separately. If a grep over the whole tree risks the
  10-minute command limit, grep one `perl-*` directory at a time and
  append. Pipe through the `cut` for that subtree and `sort -u`,
  appending to `perl-hits-env.txt` or `perl-hits-getenv.txt`. Then
  `sort -u` each file again.
- [ ] **Step 2: Extract names.** For the env hits, use
  `cut -d'{' -f2 | grep -oE '[A-Za-z_][A-Za-z0-9_]*'`. For the getenv
  hits, use `cut -d'(' -f2` and the same `grep -oE`. Each hit line
  gives exactly one name. Both streams go into
  `sort | uniq -c | sort -rn`, saved as `perl-counts.txt`, and into
  `sort -u`, saved as `perl-names.txt`.
- [ ] **Step 3: Check.** `head -20 $WORK/perl-counts.txt` lists `HOME`
  and `PATH` among the top names, and `PERL5LIB` appears in
  `perl-names.txt`.

### Task 3: Draft Perl entries for new names

**Files:**
- Read: `$WORK/perl-names.txt`, `$WORK/perl-hits-*.txt`,
  `$WORK/shell-names.txt`, `/Users/brian/Dev/perl-concordance/environment.yml`,
  and the source files the hits point to (under any one
  `/usr/local/perls/perl-*/` that has them)
- Create: `$WORK/exclude.txt`, `$WORK/perl-candidates.txt`,
  `$WORK/perl-overlap.txt`, `$WORK/perl-batch-<N>.yml`,
  `$WORK/perl-skipped-<N>.txt`

**Interfaces:**
- Consumes: Task 1's `shell-names.txt` and Task 2's files.
- Produces: `perl-batch-<N>.yml` files, each a YAML list of records with
  `language: [perl]`, in the field order above. `perl-overlap.txt`
  has lines `NAME: Module, Module, Module` for names that are also in
  `shell-names.txt`.

- [ ] **Step 1: Build the candidate list.** Write the existing names
  (`grep '^- name:' environment.yml | cut -c9-`) and `shell-names.txt`
  into `exclude.txt`. Then
  `grep -vxF -f exclude.txt perl-names.txt > perl-candidates.txt`. For
  each name in `grep -xF -f shell-names.txt perl-names.txt`, find up
  to three keys with `grep -E "[{'\"(]NAME['\"}]" perl-hits-*.txt | head`
  and write the line to `perl-overlap.txt`.
- [ ] **Step 2: Split `perl-candidates.txt` into batches** of 60 names,
  in order. Each batch can go to its own agent.
- [ ] **Step 3: Draft each entry.** For each name in a batch, find its
  hits with the same grep, read the code around one hit and the
  module's POD if it has any, then write an entry. `read_by` lists up
  to five modules, converting keys such as `Foo/Bar.pm` to
  `Foo::Bar` (drop an arch prefix such as `darwin-2level/`). `docs`
  points to the module's MetaCPAN page, or to perldoc for core
  modules. When the purpose isn't clear, add `NAME<TAB>reason` to
  `perl-skipped-<N>.txt` instead.
- [ ] **Step 4: Check each batch.** No name repeats
  (`grep '^- name:' | sort | uniq -d` prints nothing), and
  `grep -c '^  language: \[perl\]'` equals the entry count. Task 6
  checks the `lc` order.

### Task 4: Merge into a proposed environment.yml

**Files:**
- Read: `/Users/brian/Dev/perl-concordance/environment.yml`, Task 1's
  and Task 3's outputs
- Create: `$WORK/environment-proposed.yml`

**Interfaces:**
- Consumes: everything Tasks 1 to 3 produced.
- Produces: `$WORK/environment-proposed.yml`, the complete file the
  main session will offer to the user.

- [ ] **Step 1: Copy the project file's header comment,** adding
  `language` to the field list:
  `#   language list of perl, bash, zsh, fish, csh, tcsh, curl, wget, git`.
- [ ] **Step 2: Add `language: [perl]` after `name`** in every existing
  entry. Change nothing else in those entries.
- [ ] **Step 3: For names in `perl-overlap.txt`,** add `perl` to the
  shell entry's `language` (as the first item) and append the listed
  modules to its `read_by`.
- [ ] **Step 4: Merge** the existing entries, `shell.yml`, and all
  `perl-batch-*.yml` files into one list sorted by `lc name`.
- [ ] **Step 5: Fix `related`.** Remove any `related` value that isn't
  some entry's `name`, and list each removal in
  `$WORK/related-removed.txt`.
- [ ] **Step 6: Check.** `grep '^- name:' environment-proposed.yml | cut -c9- | sort | uniq -d`
  prints nothing, and the count of `^- name:` lines equals the
  existing count plus the shell and Perl batch counts.

### Task 5: Verify the proposal

**Files:**
- Read: `$WORK/environment-proposed.yml`
- Create: `$WORK/environment.diff`, `$WORK/report.md`

- [ ] **Step 1: Make the diff.**
  `diff -u /Users/brian/Dev/perl-concordance/environment.yml $WORK/environment-proposed.yml > $WORK/environment.diff`
- [ ] **Step 2: Check that nothing was removed.**
  `grep '^-[^-]' $WORK/environment.diff` prints nothing.
- [ ] **Step 3: Check the fields.** Every entry has `language:` (the
  count of `^  language:` equals the count of `^- name:`), and
  `grep '^  language:' ... | sort | uniq -c` shows only allowed
  values.
- [ ] **Step 4: Write `$WORK/report.md`**, giving counts of added
  entries by language, the skipped names from all the skip files, the
  `related` removals, and anything a step could not check.

### Task 6: User approval and install (main session only)

- [ ] **Step 1: Show the user** `$WORK/report.md` and the path to
  `$WORK/environment.diff`, and ask for approval. This follows the
  user's rule to show a diff before editing.
- [ ] **Step 2: On approval,** copy the proposed file over
  `/Users/brian/Dev/perl-concordance/environment.yml`.
- [ ] **Step 3: Load it with YAML::PP,** with the user's approval to run
  `perl`. Check that names are in `lc name` order and unique, that
  `summary` is one or two sentences, that `language` values are
  allowed, and that every `related` value names an entry. Fix any
  problems before calling the work done. The agents can't check the
  order themselves.
