use strict;
use warnings;

use File::Spec;
use File::Temp qw(tempdir);
use Test::More;

my $script = File::Spec->catfile( 'bin', 'build-site' );
ok -e $script, "$script exists" or BAIL_OUT("no $script");

my $tmp = tempdir( CLEANUP => 1 );
my $out = File::Spec->catdir( $tmp, 'out' );

write_file( "$tmp/environment.yml", <<'YAML' );
- name: 'A<B&C'
  language: [perl]
  summary: Uses "quotes" & <tags>.
  related: [PERL5LIB, NOPE]
- name: PERL5LIB
  language: [perl]
  summary: Library path.
  read_by: [perl, DBI, cpanm, 'Test::HTTP::cookie-server']
  set_by: [local::lib]
  docs: https://perldoc.perl.org/perlrun
YAML

write_file( "$tmp/files.yml", <<'YAML' );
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
  related: [.#autoinstall.failed]
YAML

mkdir "$tmp/pod_index" or die "$tmp/pod_index: $!";
write_file( "$tmp/pod_index/5.42.0.yml", <<'YAML' );
perl_version: 5.42.0
perl_path: /perls/perl-5.42.0
manifest:
  pods/perlsyn.pod: {page: perlsyn, title: Perl syntax, sha256: abc}
terms:
- term: last
  kind: keyword
  files:
  - file: pods/perlsyn.pod
    hits:
    - {section: Loop Control, anchor: Loop-Control, line: 9, evidence: C, snippet: Use last., at: 4}
YAML
write_file( "$tmp/pod_index/5.44.0.yml", <<'YAML' );
perl_version: 5.44.0
perl_path: /perls/perl-5.44.0
manifest:
  pods/perlref.pod: {page: perlref, title: Perl references, sha256: abc}
  pods/perlsyn.pod: {page: perlsyn, title: Perl syntax, sha256: def}
terms:
- term: $_
  kind: variable
  files:
  - file: pods/perlsyn.pod
    hits:
    - {section: Foreach Loops, anchor: Foreach-Loops, line: 534, evidence: X, snippet: 'If VAR is omitted, $_ is <set>.', at: 19}
    - {section: '', anchor: '', line: 2, evidence: C, snippet: No mark here., at: 0}
    more: 10
- term: autovivification
  kind: concept
  files:
  - file: pods/perlref.pod
    hits:
    - {section: Autovivification, anchor: Autovivification, line: 240, evidence: X, snippet: References spring into existence.}
YAML
write_file( "$tmp/pod_index/notes.txt", "not an index\n" );

is system( $^X, $script, '--root', $tmp, '--output', $out ), 0,
	'build-site exits 0';

my %page;
foreach my $name ( qw(index.html environment.html files.html
		pod-index-5.42.0.html pod-index-5.44.0.html) ) {
	my $path = File::Spec->catfile( $out, $name );
	ok -e $path, "$name written" or next;
	$page{$name} = read_file($path);
	}

subtest 'every page' => sub {
	foreach my $name ( sort keys %page ) {
		my $p = $page{$name};
		like $p, qr/\A<!DOCTYPE html>/, "$name: doctype";
		like $p, qr{cdn\.jsdelivr\.net/npm/bootstrap\@5}, "$name: Bootstrap 5";
		like $p, qr{href="environment\.html"}, "$name: links environment";
		like $p, qr{href="files\.html"}, "$name: links files";
		like $p, qr{href="index\.html"}, "$name: links home";
		like $p, qr{<div class="gh-ribbon"><a href="https://github\.com/briandfoy/perl-concordance">Contribute on GitHub</a></div>},
			"$name: GitHub ribbon";
		like $p, qr/linear-gradient\(90deg, #3d0a91, #8540f5\)/,
			"$name: ribbon indigo gradient";
		like $p, qr/<nav class="navbar[^"]*\bsite-header\b/,
			"$name: navbar has site-header class";
		like $p, qr/\.site-header\s*\{\s*background-color: #e6f6cb;/,
			"$name: navbar complementary color";
		like $p, qr/<button[^>]*id="theme-toggle"/,
			"$name: theme toggle button";
		like $p, qr/setAttribute\('data-bs-theme'/,
			"$name: script sets Bootstrap color mode";
		like $p, qr/\[data-bs-theme="dark"\] \.site-header\s*\{/,
			"$name: dark navbar color";
		}
	};

subtest 'environment.html' => sub {
	my $p = $page{'environment.html'} // '';
	like   $p, qr/A&lt;B&amp;C/, 'name escaped';
	unlike $p, qr/A<B&C/, 'no raw name';
	like   $p, qr/&quot;quotes&quot; &amp; &lt;tags&gt;/, 'summary escaped';
	like   $p, qr/id="PERL5LIB"/, 'heading id';
	like   $p, qr{<a href="#PERL5LIB">PERL5LIB</a>}, 'related link';
	unlike $p, qr{href="#NOPE"}, 'no link to missing entry';
	like   $p, qr/NOPE/, 'missing related name shown';
	like   $p, qr{<a href="https://perldoc\.perl\.org/perlrun">},
		'docs link';
	like   $p, qr{<nav[^>]*aria-label="Jump to"}, 'jump bar';
	like   $p, qr{href="#letter-A">A</a>}, 'jump link for A';
	like   $p, qr{href="#letter-P">P</a>}, 'jump link for P';
	unlike $p, qr{href="#letter-B"}, 'no jump link for an unused letter';
	like   $p, qr{id="letter-A"}, 'anchor for A';
	like   $p, qr{id="letter-P".*id="PERL5LIB"}s, 'P anchor before PERL5LIB';
	like   $p, qr{<a href="https://metacpan\.org/pod/local::lib">local::lib</a>},
		'module with :: links to MetaCPAN';
	like   $p, qr{<a href="https://metacpan\.org/pod/DBI">DBI</a>},
		'listed single-word module links to MetaCPAN';
	unlike $p, qr{metacpan\.org/pod/(?:perl|cpanm)"}, 'tools are not linked';
	unlike $p, qr{metacpan\.org/pod/Test::HTTP::cookie-server},
		'names that are not valid package names are not linked';
	like   $p, qr{<input type="search" id="filter"}, 'filter input';
	like   $p, qr{id="filter".*aria-label="Jump to"}s, 'filter before jump bar';
	like   $p, qr{<li class="page-item" data-letter="P">}, 'jump item letter';
	like   $p, qr{<section [^>]*data-letter="P"[^>]*>\s*<h2[^>]*id="PERL5LIB"},
		'section letter';
	like   $p, qr{new RegExp\(q, 'i'\)}, 'filter uses a regex';
	like   $p, qr{searchParams\.set\('q', q\)}, 'filter kept in ?q=';
	like   $p, qr{data-fields="name language read_by set_by docs related notes module"},
		'filter fields';
	like   $p, qr{data-read_by="perl\nDBI\ncpanm\nTest::HTTP::cookie-server"},
		'read_by values';
	like   $p, qr{data-module="DBI\nlocal::lib"}, 'module values';
	like   $p, qr{data-related="PERL5LIB\nNOPE"}, 'related values';
	like   $p, qr{<button[^>]*data-bs-toggle="tooltip"[^>]*aria-label="Search syntax"[^>]*title="[^"]*&lt;code&gt;read_by:cpanm&lt;/code&gt;},
		'syntax tooltip, escaped';
	like   $p, qr{new bootstrap\.Tooltip\(el\)}, 'tooltip initialized';
	like   $p, qr{aria-label="Search syntax"[^>]*><svg [^>]*class="bi bi-question-circle"[^>]*aria-hidden="true"},
		'tooltip button shows the question-circle icon';
	};

subtest 'files.html' => sub {
	my $p = $page{'files.html'} // '';
	like   $p, qr/id="\.#autoinstall\.failed"/, 'heading id is exact name';
	like   $p, qr{href="#blib/"}, 'link to directory entry';
	like   $p, qr{href="#\.%23autoinstall\.failed"}, 'fragment encodes #';
	like   $p, qr{<a href="https://metacpan\.org/pod/Module::AutoInstall">Module::AutoInstall</a>},
		'made_by tool links to MetaCPAN';
	like   $p, qr/perl Makefile\.PL/, 'made_by command';
	unlike $p, qr{<dt[^>]*>[^<]*</dt>\s*<dd[^>]*>\s*</dd>}, 'no empty fields';
	like   $p, qr{href="#letter-\.">\.</a>}, 'jump link for .';
	like   $p, qr{href="#letter-B">B</a>}, 'jump link for b, uppercased';
	like   $p, qr{id="letter-B".*id="blib/"}s, 'B anchor before blib/';
	like   $p, qr{data-made_by="Module::AutoInstall\nperl Makefile\.PL"},
		'made_by values';
	like   $p, qr{data-module="Module::AutoInstall"}, 'made_by tool is a module';
	my @bars = $p =~ /aria-label="Jump to"/g;
	is scalar @bars, 1, 'one jump bar';
	};

subtest 'pod-index-5.44.0.html' => sub {
	my $p = $page{'pod-index-5.44.0.html'} // '';
	like   $p, qr{<title>Perl 5\.44\.0 doc index</title>}, 'title';
	like   $p, qr{<a class="nav-link active" aria-current="page" href="pod-index-5\.44\.0\.html">Doc index</a>},
		'doc index is the active nav link';
	like   $p, qr{<h2 class="h4" id="\$_"><code>\$_</code> <span class="badge[^"]*">variable</span></h2>},
		'term heading with its kind';
	like   $p, qr{<h2 class="h4" id="autovivification">autovivification },
		'a concept is not shown as code';
	like   $p, qr{<a href="https://perldoc\.perl\.org/5\.44\.0/perlsyn">perlsyn</a> <span[^>]*>&mdash; Perl syntax</span>},
		'doc link with its title';
	like   $p, qr{<a href="https://perldoc\.perl\.org/5\.44\.0/perlsyn#Foreach-Loops">Foreach Loops</a>},
		'section link';
	like   $p, qr{line 534 &middot; X&lt;&gt; entry}, 'line and evidence';
	like   $p, qr{If VAR is omitted, <mark>\$_</mark> is &lt;set&gt;\.},
		'term marked, snippet escaped';
	like   $p, qr{<a href="https://perldoc\.perl\.org/5\.44\.0/perlsyn">top of the page</a>[^\n]*No mark here\.</li>},
		'a hit with no section links the doc, and a wrong offset marks nothing';
	like   $p, qr{and 10 more}, 'more hits counted';
	like   $p, qr{data-fields="name kind page section evidence"}, 'filter fields';
	like   $p, qr{data-page="perlsyn" data-section="Foreach Loops" data-evidence="C\nX"},
		'filter values';
	like   $p, qr{href="#letter-%24">\$</a>}, 'jump link for $, encoded';
	like   $p, qr{href="#letter-A">A</a>}, 'jump link for A';
	like   $p, qr{This index covers <a href="https://perldoc\.perl\.org/5\.44\.0/perlref">perlref</a>, <a[^>]*>perlsyn</a>\.},
		'lists the docs';
	};

subtest 'older pod index' => sub {
	my $p = $page{'pod-index-5.42.0.html'} // '';
	like $p, qr{perldoc\.perl\.org/5\.42\.0/perlsyn#Loop-Control}, 'links its own version';
	like $p, qr{nav-link active" aria-current="page" href="pod-index-5\.44\.0\.html"},
		'nav still points to the newest';
	like $page{'environment.html'} // '', qr{href="pod-index-5\.44\.0\.html">Doc index</a>},
		'other pages link the newest doc index';
	like $page{'index.html'} // '', qr{<a href="pod-index-5\.44\.0\.html">Doc index</a>.*2 Perl terms from 2 core docs of perl 5\.44\.0}s,
		'home page card';
	ok ! -e File::Spec->catfile( $out, 'pod-index-notes.html' ), 'other files skipped';
	};

subtest 'no jump bar on index.html' => sub {
	unlike $page{'index.html'} // '', qr/aria-label="Jump to"/,
		'index has no jump bar';
	unlike $page{'index.html'} // '', qr/id="filter"/,
		'index has no filter';
	};

subtest 'index.html' => sub {
	my $p = $page{'index.html'} // '';
	like $p, qr/concordance/i, 'mentions the concordance';
	like $p, qr{<a href="https://github\.com/briandfoy/perl-concordance">},
		'links the repository';
	};

done_testing();

sub write_file {
	my( $path, $text ) = @_;
	open my $fh, '>:encoding(UTF-8)', $path or die "$path: $!";
	print {$fh} $text;
	close $fh;
	}

sub read_file {
	my( $path ) = @_;
	open my $fh, '<:encoding(UTF-8)', $path or die "$path: $!";
	local $/;
	<$fh>;
	}
