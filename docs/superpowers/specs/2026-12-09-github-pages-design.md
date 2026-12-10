# GitHub Pages site: design

## Intent

A simple public website for the concordance: a landing page that
briefly explains the project, plus one page each for the environment
variables and the file names. `environment.yml` and `files.yml` stay
the single source of truth; the site is generated from them so it
never drifts.

## Goals, non-goals

- Goals: three pages, HTML5 and Bootstrap 5, rebuilt and published
  automatically on every push to `master`.
- Non-goals: search, JavaScript filtering, a custom domain, a
  command-line tool, publishing to GitLab/Codeberg/Bitbucket pages.
- Anti-goal: hand-maintained copies of the data in HTML.

## Approaches

- **A. Generate in GitHub Actions (chosen).** A Perl script builds the
  pages; a workflow runs it and deploys with GitHub's Pages actions.
  No extra branch; the site always matches `master`.
- B. Generate locally and commit to `gh-pages`. Avoids Actions, but the
  site only updates when someone remembers to rebuild.
- C. Hand-written HTML. Drifts from the YAML; ruled out.

## Design

- `bin/build-site` (Perl, `YAML::PP` as the other scripts use): reads
  both YAML files and writes `_site/index.html`,
  `_site/environment.html`, `_site/files.html`. HTML is escaped with a
  small local helper, so no extra modules are needed. Option
  `--output DIR`, default `_site`.
- Pages share one Bootstrap 5 layout loaded from the jsDelivr CDN: a
  navbar linking the three pages and a container for content.
- Data pages: one section per entry, with the name as a heading
  (with an `id` so entries can be linked as `files.html#META.json`), the
  summary, and the other fields shown as a definition list when
  present. URLs in `docs` become links; `related` names link to their
  entries on the same page.
- `.github/workflows/pages.yml`: on push to `master` (and manually),
  install `YAML::PP` with cpanm on `ubuntu-latest`, run
  `bin/build-site`, then `actions/upload-pages-artifact` and
  `actions/deploy-pages`.
- `_site/` goes in `.gitignore`.
- `docs/design.md`: drop "no web page" from the non-goals.

## Left to the builder

Exact wording of the landing page; visual details within plain
Bootstrap.

## One-time manual step

In the GitHub repo settings, set Pages → Source to "GitHub Actions".
