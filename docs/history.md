# How the Perl concordance site was built

This is the order in which the concordance and its site came
together, from the first data file to the site as it is now.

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

## 1. The first data

The project started with a list of names drawn from Claude's
training data: what it already knew about Perl distributions, build
trees, and CPAN tools. None of it was checked against a source at
this point. The first version held:

- `files.yml`, 73 names from distributions, build trees, CPAN client
  directories, and CPAN mirrors.
- `environment.yml`, the same idea for environment variables.
- `xt/yaml-format.t`, which checks the structure of `files.yml`, and
  a `.yamllint` config.
- The design and two plans in `docs/`.

## 2. Filling in the data, one tool at a time

Next came entries for one tool or family at a time. From here on, the
details come from that tool's own source or documentation: the
installed modules, or the source on GitHub when it wasn't installed. When a source
couldn't be read, the entry says so instead of guessing. Cursor's
docs are one example.

The tools came in this order:

1. **Authoring tools**: Dist::Zilla and Minilla, Module::Install,
   Module::Build, and more ExtUtils::MakeMaker files.
2. **MakeMaker on VMS**: `pm_to_blib.ts`, `Descrip.MMS`,
   `Descrip.MMS_old`, and `Makeaperl.MMS`, from ExtUtils::MM_VMS.
3. **Installers and local libraries**: Carton, local::lib, cpanm,
   CPAN.pm, and CPAN::Reporter. `metabase_id.json` holds a secret, so
   its entry says never to commit it. A large scan of environment
   variables also filled out `environment.yml` at this point.
4. **Perl version managers**: perlbrew, plenv, and perl-build.
5. **cpm and change logs**: App::cpm's files, plus the change-log
   names MetaCPAN and the CPANTS `has_changelog` check accept.
6. **READMEs and AI agent files**: the README names CPANTS accepts,
   and the instruction files for AI coding agents, such as
   `AGENTS.md`, `CLAUDE.md`, `.cursorrules`, and `rules/`.
7. **Code quality tools**: Perl::Tidy and Perl::Critic, then
   Test::Perl::Critic and tidyall.
8. **Coverage and profiling**: Devel::Cover and Devel::NYTProf.
9. **Testing tools**: Test::Pod and Test::Pod::Coverage, prove,
   Test2::Harness's yath, and Test::Spelling with Dist::Zilla's
   Test::PodSpelling.
10. **Pod::Weaver**: it writes no files, so `weaver.ini` got notes on
    how the file is found instead of new entries.

Then came a cleanup: 49 environment variables from the scan were
dropped because only test files read them and no module sets them.

## 3. A lookup tool

`bin/envvar` prints the `environment.yml` entries whose names match
the given patterns, one line each or as JSON with `--json`.

## 4. The web site

- GitHub's starter Pages workflow, `static.yml`, was added from the
  GitHub interface. It was removed later (step 6).
- The design and plan for a GitHub Pages site, in
  [the spec](superpowers/specs/2026-12-09-github-pages-design.md) and
  [the plan](superpowers/plans/2026-12-09-github-pages.md).

The site design chose to generate the pages in GitHub Actions. The
alternative, hand-written HTML, would drift from the YAML. The site
would have three pages: a landing page, the environment variables,
and the file names. Each entry would have its own anchor, so a link
such as `files.html#META.json` goes straight to it.

- `bin/build-site` reads both YAML files and writes the three
  Bootstrap 5 pages into `_site/`. `xt/build-site.t` tests it.
- `.github/workflows/pages.yml` builds the site on every push to
  `master` and deploys it to GitHub Pages. `_site/` went into
  `.gitignore`.

The site then moved to its own address, concordance.theperlreview.com:

1. Set up the subdomain in DNS, then wait until `dig` can resolve it.
2. Add it as the custom domain in the repository's GitHub Pages
   settings. GitHub then checks that the name resolves.
3. Wait a couple of hours for GitHub to issue the SSL certificate.
4. If the certificate fails, remove the custom domain from the Pages
   settings and add it again to start over.

Then came small changes to the look, each with a test in
`xt/build-site.t`:

- A link to the repository from the landing page.
- A "Contribute on GitHub" corner ribbon on every page, colored with
  an indigo gradient.
- A navbar in indigo's complementary color.
- A light and dark mode toggle.

## 5. Inviting contributions

- `CONTRIBUTING.md` explains how to add or fix entries. It was then
  linked to the issues page and the data files, and pointed at
  concordance.theperlreview.com.
- An issue template.
- Data::Rx schemas for both data files, in `schema/`, checked by
  `xt/schema.t`. Contributors get a clear error when an entry has the
  wrong shape.

## 6. Making CI check the data

The goal was that bad data never reaches the site, and that pull
requests get checked before they are merged.

1. The Pages workflow runs the `xt/` tests, and a failing test stops
   the deploy. CPAN modules are installed into `~/perl5` and cached,
   keyed on the perl version and the module list.
2. The caches are saved right after installing, so a fresh install
   is kept even when the tests fail. yamllint got its own cached
   virtual environment.
3. The module list became a standard `cpanfile`.
4. Several tries at testing pull requests and other branches in
   `pages.yml` ended in a separate `check-yaml.yml` workflow for pull
   requests and other branches. `pages.yml` went back to running only
   on `master`.
5. The YAML linter moved from yamllint to ryl, a prebuilt binary that
   the workflows check against its release's SHA-256 and cache.
   `xt/yaml-format.t` still falls back to yamllint when ryl isn't
   installed. The config was migrated to `.ryl.toml`.
6. GitHub's starter `static.yml` was removed. It deployed the raw
   repository and raced `pages.yml`.
7. `cpanfile` now lists every module that `bin/` and `xt/` use. The
   workflows always run cpanm, so a restored cache still picks up new
   modules.
8. The workflows' actions were updated to releases that run on
   Node 24.

## 7. Easier browsing

- A jump bar of first characters at the top of each list page.
- Module names in `read_by`, `set_by`, and `made_by` link to
  MetaCPAN. Names with `::` always link. Single-word names link only
  when they appear on a short list of known modules.

## Where it stands

- `files.yml` and `environment.yml` are the single source of truth,
  checked by format and schema tests.
- `bin/build-site` turns them into the site, which GitHub Actions
  tests and deploys from `master`.
- `check-yaml.yml` checks pull requests and other branches without
  deploying them.
- `bin/envvar` and `bin/dictionary` give command-line and Markdown
  views of the same data.
