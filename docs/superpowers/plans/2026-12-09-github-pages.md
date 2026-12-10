# GitHub Pages Site Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Generate a three-page Bootstrap 5 site from `environment.yml`
and `files.yml` and publish it to GitHub Pages from Actions.

**Architecture:** `bin/build-site` reads both YAML files and writes
static HTML into `_site/`. A GitHub Actions workflow runs it on push to
`master` and deploys `_site/` with GitHub's Pages actions.

**Tech Stack:** Perl 5 with `YAML::PP`, HTML5, Bootstrap 5 from the
jsDelivr CDN, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-09-github-pages-design.md`

## Global Constraints

- Only `YAML::PP` beyond core Perl; escape HTML with a local helper.
- Bootstrap 5 from jsDelivr; no other CSS or JavaScript.
- No search or filtering.
- Output files: `index.html`, `environment.html`, `files.html`.
- Default output directory `_site`, overridable with `--output DIR`.
- Follow the existing script style in `bin/envvar`: tabs, POD with
  NAME/SYNOPSIS/DESCRIPTION/OPTIONS, `Getopt::Long`.

## Review Focus

- Names containing `<`, `&`, or quotes, and summaries with them: must
  come out escaped, never as markup.
- Names like `.#autoinstall.failed`, `_`, or `blib/`: the heading `id`
  is the exact name, and links to it percent-encode the fragment, so
  `#` becomes `%23`.
- A `related` name with no entry on the page: shown as plain text,
  not a broken link.
- Entries without optional fields: no empty `<dt>`/`<dd>` pairs.
- `made_by` items with only some of tool/file/command/docs: show only
  the parts present.

---

### Task 1: Site generator

**Files:**
- Create: `bin/build-site`
- Create: `xt/build-site.t`

**Interfaces:**
- Produces: `bin/build-site [--output DIR] [--root DIR]`, where
  `--root` is the directory holding the YAML files (default: the repo
  root, found from `$FindBin::Bin/..`). Exits 0 on success and writes the
  three pages to DIR, creating it if needed.

- [ ] **Step 1: Write the failing test `xt/build-site.t`**

The test writes small fixture YAML files into a `File::Temp` directory,
runs `$^X bin/build-site --root $tmp --output $tmp/out`, and reads the
three pages back. Fixtures and assertions:

```perl
# environment.yml fixture
- name: 'A<B&C'
  language: [perl]
  summary: Uses "quotes" & <tags>.
  related: [PERL5LIB, NOPE]
- name: PERL5LIB
  language: [perl]
  summary: Library path.
  docs: https://perldoc.perl.org/perlrun

# files.yml fixture
- name: .#autoinstall.failed
  origin: generated
  vcs: ignored
  summary: Failed prereqs.
  made_by:
    - tool: Module::AutoInstall
      command: perl Makefile.PL
  related: [blib/]
- name: blib/
  origin: generated
  vcs: ignored
  summary: Build library.
```

```perl
is system($^X, 'bin/build-site', '--root', $tmp, '--output', $out), 0,
	'build-site exits 0';
ok -e "$out/$_", "$_ written" for qw(index.html environment.html files.html);

# every page
like $page, qr/\A<!DOCTYPE html>/, ...;
like $page, qr{cdn\.jsdelivr\.net/npm/bootstrap\@5}, ...;
like $page, qr{href="environment\.html"}, ...;   # navbar
like $page, qr{href="files\.html"}, ...;

# environment.html
like   $env, qr/A&lt;B&amp;C/;
unlike $env, qr/A<B&C/;
like   $env, qr/&quot;quotes&quot; &amp; &lt;tags&gt;/;
like   $env, qr/id="PERL5LIB"/;
like   $env, qr{<a href="#PERL5LIB">PERL5LIB</a>};
unlike $env, qr{href="#NOPE"};
like   $env, qr/NOPE/;
like   $env, qr{<a href="https://perldoc\.perl\.org/perlrun">};

# files.html
like   $files, qr/id="\.#autoinstall\.failed"/;
like   $files, qr{href="#blib/"};
like   $files, qr/Module::AutoInstall/;
like   $files, qr/perl Makefile\.PL/;
unlike $files, qr{<dt>[^<]*</dt>\s*<dd>\s*</dd>};   # no empty fields
```

Also check that a link to `.#autoinstall.failed` from another entry
would be `href="#.%23autoinstall.failed"`: give `blib/` a
`related: [.#autoinstall.failed]` and assert
`like $files, qr{href="#\.%23autoinstall\.failed"}`.

- [ ] **Step 2: Run it to verify it fails**

Run: `prove xt/build-site.t`
Expected: FAIL, `bin/build-site` does not exist.

- [ ] **Step 3: Implement `bin/build-site`**

Functions (all in the script):
- `html(Str) -> Str`: escape `& < > " '`.
- `frag(Str) -> Str`: percent-encode characters outside
  `[A-Za-z0-9._~/-]` for use after `#`.
- `page(title => Str, active => Str, body => Str) -> Str`: the shared
  HTML5 layout, `lang="en"`, viewport meta, Bootstrap 5 CSS and bundle
  JS from jsDelivr, a navbar with the project name linking to
  `index.html` and nav links to `environment.html` ("Environment
  variables") and `files.html` ("Files"), and a `<main class="container">`.
- `entries_html(\@entries, \@fields) -> Str`: one `<section>` per entry
  with `<h2 id="NAME"><code>NAME</code></h2>`, the summary as a
  paragraph, then a `<dl class="row">` of the listed fields that are
  present. Lists join with commas; `docs` is a link; `related` names
  link to `#frag(name)` only if that name exists on the page;
  `made_by` items render as one line each from the parts present.

Field order: environment `language read_by set_by docs related notes`;
files `origin vcs made_by read_by location related notes`.

The landing page: a heading, two or three sentences saying what the
concordance is (environment variables and file names that perl and
the CPAN toolchain read, write, or leave behind), and two cards linking
to the subpages with each one's entry count.

- [ ] **Step 4: Run the test to verify it passes**

Run: `prove xt/build-site.t`
Expected: PASS.

- [ ] **Step 5: Build the real site and look at it**

Run: `bin/build-site && ls _site`
Expected: the three files; open `_site/index.html` in a browser and
check the navbar and both subpages render.

- [ ] **Step 6: Commit**

```bash
git add bin/build-site xt/build-site.t
git commit -m "Add bin/build-site to generate the Pages site"
```

### Task 2: Publish with GitHub Actions

**Files:**
- Create: `.github/workflows/pages.yml`
- Modify: `.gitignore` (add `_site/`)
- Modify: `docs/design.md:17` (drop "no web page" from the non-goals)

**Interfaces:**
- Consumes: `bin/build-site --output _site` from Task 1.

- [ ] **Step 1: Write `.github/workflows/pages.yml`**

- Triggers: `push` to `master`, and `workflow_dispatch`.
- `permissions: { contents: read, pages: write, id-token: write }`.
- `concurrency: { group: pages, cancel-in-progress: false }`.
- Job `build` on `ubuntu-latest`: `actions/checkout@v4`;
  `sudo apt-get install -y cpanminus` then `cpanm --notest YAML::PP`
  (use `sudo` with cpanm); `perl bin/build-site --output _site`;
  `actions/upload-pages-artifact@v3` with `path: _site`.
- Job `deploy`, `needs: build`, environment `github-pages` with
  `url: ${{ steps.deployment.outputs.page_url }}`; step
  `actions/deploy-pages@v4` with `id: deployment`.

- [ ] **Step 2: Lint it**

Run: `yamllint .github/workflows/pages.yml`
Expected: no errors (fix to match `.yamllint`).

- [ ] **Step 3: Update `.gitignore` and `docs/design.md`**

Add `_site/` to `.gitignore`. In `docs/design.md`, remove "no web
page" from the non-goals line, keeping the rest.

- [ ] **Step 4: Verify**

Run: `bin/build-site && git status --short`
Expected: `_site/` does not appear.

- [ ] **Step 5: Commit**

```bash
git add .github/workflows/pages.yml .gitignore docs/design.md
git commit -m "Publish the site to GitHub Pages from Actions"
```

After pushing, the repo owner sets Settings → Pages → Source to
"GitHub Actions" once.
