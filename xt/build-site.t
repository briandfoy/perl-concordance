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

is system( $^X, $script, '--root', $tmp, '--output', $out ), 0,
	'build-site exits 0';

my %page;
foreach my $name ( qw(index.html environment.html files.html) ) {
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
