# How the Perl concordance site was built

This is the history of the work, from the first data file on
2026-12-02 to the site as it stands on 2026-12-10. It follows the git
history, so each step names the commits it covers. Almost every
commit was written with Claude, as the `Co-Authored-By` lines show.

## The idea

Someone finds an unfamiliar file in a Perl distribution, checkout, or
build tree and wants to know what it is, what made it, and whether to
commit it. The concordance answers that from one hand-edited data
file. Anything else, such as a web page or a command-line tool, is
generated from that data so it can't drift.

The design is in [design.md](design.md). The main decisions:

- **One YAML file**, `files.yml`, with one entry per exact file or
  directory name. YAML allows comments and readable prose. JSON was
  rejected as painful to write by hand, and one file per entry as
  awkward.
- **Fixed fields**: `name`, `origin` (hand-written, generated or
  either), `vcs` (tracked, ignored or varies), and `summary` are
  required. `made_by`, `read_by`, `related`, `notes`, and `location`
  are optional.
- **No claims that common names are Perl-only.** An entry for
  `Makefile` or `Changes` describes what the name means in a Perl
  context.

## Step 1: the first data (2026-12-02)

Commit `2e30b3f` started the project with:

- `files.yml`, 73 names from distributions, build trees, CPAN client
  directories, and CPAN mirrors.
- `environment.yml`, the same idea for environment variables.
- `xt/yaml-format.t`, which checks the structure of `files.yml`, and
  a `.yamllint` config.
- The design and two plans in `docs/`.

## Step 2: filling in the data, one tool at a time (2026-12-02)

Most of the first day went to adding entries tool by tool. Each
commit covers one tool or family. The details come from that tool's
own source or documentation: the installed modules, or the source on
GitHub when it wasn't installed. When a source couldn't be read, the
entry says so instead of guessing. Cursor's docs are one example.

The order of the work:

1. **Authoring tools**: Dist::Zilla and Minilla (`70d7937`),
   Module::Install (`0f64aec`), Module::Build (`dac7a57`), and more
   ExtUtils::MakeMaker files (`40bed1c`).
2. **MakeMaker on VMS**: `pm_to_blib.ts`, `Descrip.MMS`,
   `Descrip.MMS_old`, and `Makeaperl.MMS`, from ExtUtils::MM_VMS
   (`c9b073a`, `bf5637d`, `65b278c`).
3. **Installers and local libraries**: Carton (`ef2f83e`), local::lib
   (`0316827`), cpanm (`0ffa495`), CPAN.pm (`09c0b8d`), and
   CPAN::Reporter (`5c51d14`). `metabase_id.json` holds a secret, so
   its entry says never to commit it. The Carton commit also brought
   in the large scan of environment variables in `environment.yml`.
4. **Perl version managers**: perlbrew (`ba32aca`), plenv
   (`6af7b13`), and perl-build (`27c3f84`).
5. **cpm and change logs**: App::cpm's files, plus the change-log
   names MetaCPAN and the CPANTS `has_changelog` check accept
   (`9987adb`, `b00b1bf`).
6. **READMEs and AI agent files**: the README names CPANTS accepts,
   and the instruction files for AI coding agents, such as
   `AGENTS.md`, `CLAUDE.md`, `.cursorrules`, and `rules/` (`f0a9d5e`,
   `9ef9f90`).
7. **Code quality tools**: Perl::Tidy and Perl::Critic (`b04b5c5`),
   Test::Perl::Critic and tidyall (`030f53d`).
8. **Coverage and profiling**: Devel::Cover and Devel::NYTProf
   (`6becb8b`).
9. **Testing tools**: Test::Pod and Test::Pod::Coverage (`bf87822`),
   prove (`d60e9a1`), Test2::Harness's yath (`ac8a013`), and
   Test::Spelling with Dist::Zilla's Test::PodSpelling (`a96b1d5`,
   `754344d`).
10. **Pod::Weaver** (`6f69645`): it writes no files, so `weaver.ini`
    got notes on how the file is found instead of new entries.

The day ended with a cleanup (`77115b2`): 49 environment variables
from the scan were dropped because only test files read them and no
module sets them.

## Step 3: a lookup tool (2026-12-03)

`bin/envvar` (`58db033`) prints the `environment.yml` entries whose
names match the given patterns, one line each or as JSON with
`--json`.

## Step 4: toward a web page (2026-12-09)

- Module::Starter's `~/.module-starter/config` joined the data
  (`b707c71`).
- GitHub's starter Pages workflow, `static.yml`, was added from the
  GitHub interface (`9202e29`). It was removed later (Step 8).
- `bin/dictionary` (`cb91620`) prints `files.yml` as one Markdown
  page: a letter index, then a section per letter. It ignores leading
  punctuation when alphabetizing, so `.perltidyrc` files under P.
- The design and plan for a GitHub Pages site (`3a6d8e3`), in
  [the spec](superpowers/specs/2026-12-09-github-pages-design.md) and
  [the plan](superpowers/plans/2026-12-09-github-pages.md).

The site design chose to generate the pages in GitHub Actions. The
alternatives were committing built pages to a `gh-pages` branch,
which only updates when someone remembers to rebuild, and
hand-written HTML, which drifts from the YAML. The site would have
three pages: a landing page, the environment variables, and the file
names. Each entry would have its own anchor, so a link such as
`files.html#META.json` goes straight to it.

## Step 5: building and publishing the site (2026-12-10)

- `bin/build-site` (`7ebebcc`) reads both YAML files and writes the
  three Bootstrap 5 pages into `_site/`. `xt/build-site.t` tests it.
- `.github/workflows/pages.yml` (`714a074`) builds the site on every
  push to `master` and deploys it to GitHub Pages. `_site/` went into
  `.gitignore`.

## Step 6: the look of the site (2026-12-10)

Small changes, each with a test in `xt/build-site.t`:

- A link to the repository from the landing page (`54bdb9e`).
- A "Contribute on GitHub" corner ribbon on every page (`31f8e36`),
  colored with an indigo gradient (`35b78de`).
- A navbar in indigo's complementary color (`1c613bf`).
- A light and dark mode toggle (`9f24ba3`).

## Step 7: inviting contributions (2026-12-10)

- `CONTRIBUTING.md` (`f1806e4`) explains how to add or fix entries.
  Later commits linked it to the issues page and the data files
  (`d827344`) and pointed it at concordance.theperlreview.com
  (`447b6d6`).
- An issue template (`eae94e6`).
- Data::Rx schemas for both data files, in `schema/`, checked by
  `xt/schema.t` (`6ba53c9`). Contributors get a clear error when an
  entry has the wrong shape.

## Step 8: making CI check the data (2026-12-10)

The goal was that bad data never reaches the site, and that pull
requests get checked before they are merged.

1. The Pages workflow runs the `xt/` tests, and a failing test stops
   the deploy. CPAN modules are installed into `~/perl5` and cached,
   keyed on the perl version and the module list (`7c52777`).
2. The caches are saved right after installing, so a fresh install
   is kept even when the tests fail. yamllint got its own cached
   virtual environment (`6037352`).
3. The module list became a standard `cpanfile` (`e44d24f`).
4. Several tries at testing pull requests and other branches in
   `pages.yml` (`3a35659`, `7fe23bc`, `f3b60fd`) ended in a separate
   `check-yaml.yml` workflow for pull requests and other branches.
   `pages.yml` went back to running only on `master` (`3c9f171`).
5. The YAML linter moved from yamllint to ryl (`17c3983`), a prebuilt
   binary that the workflows check against its release's SHA-256 and
   cache. `xt/yaml-format.t` still falls back to yamllint when ryl
   isn't installed. The config was migrated to `.ryl.toml`
   (`379db3b`).
6. GitHub's starter `static.yml` was removed (`1758fd5`). It deployed
   the raw repository and raced `pages.yml`.
7. `cpanfile` now lists every module that `bin/` and `xt/` use
   (`398c2e1`). The workflows always run cpanm, so a restored cache
   still picks up new modules (`dd60b22`).
8. The workflows' actions were updated to releases that run on
   Node 24 (`704ac24`).

## Step 9: easier browsing (2026-12-10)

- A jump bar of first characters at the top of each list page
  (`9430304`).
- Module names in `read_by`, `set_by`, and `made_by` link to MetaCPAN
  (`3d19c81`). Names with `::` always link. Single-word names link
  only when they appear on a short list of known modules.

## Where it stands

- `files.yml` and `environment.yml` are the single source of truth,
  checked by format and schema tests.
- `bin/build-site` turns them into the site, which GitHub Actions
  tests and deploys from `master`.
- `check-yaml.yml` checks pull requests and other branches without
  deploying them.
- `bin/envvar` and `bin/dictionary` give command-line and Markdown
  views of the same data.
