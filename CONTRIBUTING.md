# Contributing

This project is a concordance of the environment variables and file
names that perl and the CPAN toolchain read, write, or leave behind.
The data lives in two hand-edited YAML files, and the website at
https://concordance.theperlreview.com/ is generated from them.

Corrections, new entries, and better links are all welcome.

## Ways to help

- **Report a problem or a missing name:** open an issue on the
  [issues page](https://github.com/briandfoy/perl-concordance/issues).
  Say what the name is, what reads or makes it, and where it's
  documented, if you know.
- **Fix or add an entry:** edit [`environment.yml`](environment.yml)
  or [`files.yml`](files.yml) and open a pull request.

## The data files

| File              | What it holds                                               |
|-------------------|-------------------------------------------------------------|
| `environment.yml` | environment variables that perl, CPAN tools, and shells use |
| `files.yml`       | file and directory names found in Perl distributions        |

Each file starts with a comment that lists its fields. Some rules
apply to both:

- Keep entries sorted case-insensitively by `name`.
- A `summary` is one or two sentences.
- Names in `related` must be names of other entries in the same file.
- `docs` links are `https` URLs. For modules and tools, prefer their
  MetaCPAN pages.
- Describe what the name means in a Perl context. Don't claim common
  names, such as `Makefile` or `Changes`, as Perl-only.

### `files.yml`

| Field      | Required                   | Meaning                                                           |
|------------|----------------------------|-------------------------------------------------------------------|
| `name`     | yes                        | exact name; directories end in `/`                                |
| `origin`   | yes                        | `hand-written`, `generated`, or `either`                          |
| `vcs`      | yes                        | `tracked`, `ignored`, or `varies` (explain in `notes`)            |
| `summary`  | yes                        | one or two sentences                                              |
| `made_by`  | if `generated` or `either` | list of `{ tool, file, command, docs }`; only `tool` required     |
| `read_by`  | no                         | tools or modules that consume it                                  |
| `related`  | no                         | other names in this file                                          |
| `notes`    | no                         | free text: safe to delete? history? why `vcs` varies              |
| `location` | no                         | list of places it's found, such as `~/.cpan/`; omit for top level |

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
  read_by: [cpan, cpanm, CPAN::Meta]
  related: [META.json, MYMETA.yml]
```

### `environment.yml`

| Field      | Required | Meaning                                                                                             |
|------------|----------|-----------------------------------------------------------------------------------------------------|
| `name`     | yes      | exact variable name                                                                                 |
| `language` | yes      | list from `perl`, `bash`, `zsh`, `fish`, `csh`, `tcsh`, `curl`, `wget`, `git`, `gh`, `tar`, `posix` |
| `summary`  | yes      | one or two sentences                                                                                |
| `read_by`  | no       | tools or modules that read it                                                                       |
| `set_by`   | no       | tools or modules that set it for their children                                                     |
| `docs`     | no       | an `https` URL for the main documentation                                                           |
| `related`  | no       | other names in this file                                                                            |
| `notes`    | no       | anything else: typical values, gotchas, history                                                     |

Example:

```yaml
- name: PERL5LIB
  language: [perl]
  summary: >-
    Directories, separated like PATH, to search for modules before the
    standard library directories.
  read_by: [perl]
  set_by: [local::lib]
  docs: https://perldoc.perl.org/perlrun#PERL5LIB
  related: [PERLLIB, PERL_LOCAL_LIB_ROOT]
  notes: >-
    Ignored under taint mode (-T). local::lib and Carton set it.
```

## Checking your change

The tests in `xt/` check the YAML and the site generator. They need
the CPAN modules listed in [`cpanfile`](cpanfile), and a YAML
linter: [`ryl`](https://github.com/owenlamont/ryl) if it's installed,
otherwise `yamllint`:

```bash
cpanm --installdeps .
```

```bash
prove xt/
```

`xt/schema.t` checks every entry in both files against the
[Data::Rx](https://metacpan.org/pod/Data::Rx) schemas in
[`schema/`](schema/): the required and optional fields, their types,
and the allowed values. `xt/yaml-format.t` checks the rules for
`files.yml` that a schema can't express, such as sort order and
`related` names that exist. Those rules aren't checked for
`environment.yml` yet, so follow them by hand.

To see the website with your change, build it and open
`_site/index.html` in a browser:

```bash
bin/build-site
```

## The website

`bin/build-site` writes the pages to `_site/`, which git ignores. When
a change lands on `master`, the GitHub Actions workflow in
`.github/workflows/pages.yml` rebuilds the site and publishes it, so
you never need to commit generated HTML.
