use strict;
use warnings;
use utf8;

use Digest::SHA;
use File::Path qw(make_path);
use File::Spec;
use File::Temp qw(tempdir);
use Test::More;
use YAML::PP;

binmode Test::More->builder->$_, ':encoding(UTF-8)'
	for qw(output failure_output todo_output);

my $script = File::Spec->catfile( 'bin', 'build-index' );
ok -e $script, "$script exists" or BAIL_OUT("no $script");

my $tmp  = tempdir( CLEANUP => 1 );
my $perl = File::Spec->catdir( $tmp, 'perl-5.99.0' );
my $lib  = File::Spec->catdir( $perl, 'lib', '5.99.0' );
my $pods = File::Spec->catdir( $lib, 'pods' );
make_path($pods);

write_file( "$lib/strict.pm", "1;\n" );
make_path("$lib/fixture-arch");
write_file( "$lib/fixture-arch/Config.pm", "1;\n" );
write_file( "$lib/fixture-arch/re.pm", "1;\n" );

my $words = File::Spec->catfile( $tmp, 'words' );
write_file( $words, join "\n",
	qw(array begin closure date lexical reference the user), '' );

my $allow = File::Spec->catfile( $tmp, 'allow.yml' );
write_file( $allow, <<'YAML' );
- term: lexical
  why: Lexical variables.
YAML

write_file( "$pods/perlglossary.pod", <<'POD' );
=head1 NAME

perlglossary - fixture glossary

=over 4

=item array

An ordered list of values.

=item closure

An anonymous subroutine that keeps its lexical variables.

=back

=cut
POD

write_file( "$pods/perlfunc.pod", <<'POD' );
=head1 NAME

perlfunc - fixture functions

=head2 Perl Functions by Category

=over 4

=item Functions for fixtures
X<fixture function>

L<C<abs>|/abs VALUE>,
L<C<keys>|/keys HASH>

=back

=head2 Alphabetical Listing of Perl Functions

=over 4

=item abs VALUE
X<abs> X<absolute>

=item abs

Returns the absolute value of its argument.

=over 4

=item (minimum)

A nested item, not a function.

=back

=item keys HASH
X<keys>

Returns the keys of a hash. Nothing else.

=back

=cut
POD

write_file( "$pods/perlvar.pod", <<'POD' );
=head1 NAME

perlvar - fixture variables

=over 4

=item $_
X<$_>

The default input space.

=back

=cut
POD

my $long = 'This sentence goes on ' x 12 . 'until C<abs> appears near the end.';

write_file( "$pods/perlfixture.pod", <<"POD" );
=head1 NAME
X<fixture>

perlfixture - fixture prose

=head1 Autovivification
X<autovivification>

References spring into existence. More text follows.

=head2 Sentences

Use e.g. C<keys %h> to get keys. Then stop.

Since 5.44.0 the C<\$_> variable is fine. Another sentence.

Concatenate with C<\$a . \$b> and C<abs>. Next sentence.

A hash in plain prose, and C<\$x> and C<foo>, are not jargon.

$long

Load it with C<use strict>. Done.

The regex pragma is C<use re>. Done.

=head2 English
X<date> X<user> X<closure> X<BEGIN> X<array reference> X<keys, hash>
X<lexical>

English words that the authors indexed.

=head2 More keys

Second C<keys>.

Third C<keys>.

Fourth C<keys>.

Fifth C<keys>.

=cut
POD

my $out = File::Spec->catfile( $tmp, 'index.yml' );
my $rc = system $^X, $script, '--perl', $perl, '--output', $out,
	'--english', $words, '--allow', $allow;
is $rc, 0, 'build-index exits 0' or BAIL_OUT('build-index failed');

my $index = YAML::PP->new( schema => ['Core'] )->load_file($out);
my %terms = map { $_->{term} => $_ } @{ $index->{terms} };

sub hits {
	my( $term, $file ) = @_;
	my( $f ) = grep { $_->{file} eq "pods/$file.pod" }
		@{ $terms{$term}{files} || [] };
	return $f ? @{ $f->{hits} } : ();
	}

sub snippets { map { $_->{snippet} } hits(@_) }

is $index->{perl_version}, '5.99.0', 'version comes from the path';
is $index->{perl_path}, $perl, 'perl path';

subtest 'manifest' => sub {
	my $manifest = $index->{manifest};
	is_deeply [ sort keys %$manifest ],
		[ map { "pods/$_.pod" } qw(perlfixture perlfunc perlglossary perlvar) ],
		'every pod is in the manifest';
	foreach my $file ( sort keys %$manifest ) {
		my $sha = Digest::SHA->new(256)
			->addfile( File::Spec->catfile( $lib, $file ), 'b' )->hexdigest;
		is $manifest->{$file}{sha256}, $sha, "$file sha256";
		( my $page = $file ) =~ s{\Apods/|\.pod\z}{}g;
		is $manifest->{$file}{page}, $page, "$file page";
		}
	is $manifest->{'pods/perlfunc.pod'}{title}, 'fixture functions',
		'title from the NAME section';
	is $manifest->{'pods/perlfixture.pod'}{title}, 'fixture prose',
		'title after X<> entries in NAME';

	my %used = map { $_->{file} => 1 }
		map { @{ $_->{files} } } @{ $index->{terms} };
	is_deeply [ sort keys %used ], [ sort keys %$manifest ],
		'terms use exactly the manifest files';
	};

subtest 'jargon found' => sub {
	my( $hit ) = hits( 'autovivification', 'perlfixture' );
	is $hit->{evidence}, 'X', 'X<> entry';
	is $hit->{section}, 'Autovivification', 'section';
	is $hit->{anchor}, 'Autovivification', 'anchor';
	is $hit->{snippet}, 'References spring into existence.',
		'X<> after a heading takes the next sentence';

	is $terms{keys}{kind}, 'function', 'keys is a function';
	is $terms{keys}{files}[0]{file}, 'pods/perlfunc.pod',
		'the defining file comes first';
	is $terms{'$_'}{kind}, 'variable', '$_ is a variable';
	is $terms{strict}{kind}, 'pragma', 'use strict finds a pragma';
	is $terms{re}{kind}, 'pragma', 'use re finds a pragma in the arch dir';
	};

subtest 'not jargon' => sub {
	ok ! exists $terms{$_}, "$_ is not indexed"
		for 'hash', '$x', 'foo', 'References', 'the', '(minimum)';
	};

subtest 'English X<> entries' => sub {
	ok ! exists $terms{$_}, "$_ is plain English" for qw(date user);
	ok exists $terms{closure}, 'closure is in perlglossary';
	ok exists $terms{BEGIN}, 'BEGIN is an all-caps name';
	ok exists $terms{'array reference'}, 'array reference has a jargon word';
	ok exists $terms{'keys, hash'}, 'keys, hash has a function in it';
	ok exists $terms{lexical}, 'lexical is in the allow list';
	is_deeply [ map { $_->{evidence} } hits( 'closure', 'perlglossary' ) ],
		['glossary'], 'perlglossary entries are glossary hits';
	};

subtest 'perlfunc entries' => sub {
	my @items = grep { $_->{evidence} eq 'item' } hits( 'abs', 'perlfunc' );
	is scalar @items, 1, 'one item hit for abs';
	ok ! ( grep { $_->{section} eq 'Functions for fixtures' }
		map { hits( $_, 'perlfunc' ) } qw(abs keys) ),
		'a bare list of codes adds no hits';
	is_deeply [ snippets( 'fixture function', 'perlfunc' ) ],
		['Functions for fixtures'],
		'an X<> before a bare list takes the section as its snippet';
	};

subtest 'sentences' => sub {
	ok( ( grep { $_ eq 'Use e.g. keys %h to get keys.' }
		snippets( 'keys', 'perlfixture' ) ), 'e.g. does not end a sentence' );
	is_deeply [ snippets( '$_', 'perlfixture' ) ],
		['Since 5.44.0 the $_ variable is fine.'],
		'a version number does not end a sentence';
	ok( ( grep { $_ eq 'Concatenate with $a . $b and abs.' }
		snippets( 'abs', 'perlfixture' ) ), 'a period in C<> does not end a sentence' );
	};

subtest 'long snippets' => sub {
	my( $long ) = grep { /appears near the end/ } snippets( 'abs', 'perlfixture' );
	ok defined $long, 'found the long sentence' or return;
	cmp_ok length $long, '<=', 162, 'cut to about 160 characters';
	like $long, qr/\A…/, 'marks the cut';
	like $long, qr/\babs\b/, 'keeps the term';
	};

subtest 'hit cap' => sub {
	my( $f ) = grep { $_->{file} eq 'pods/perlfixture.pod' }
		@{ $terms{keys}{files} };
	is scalar @{ $f->{hits} }, 3, 'three hits kept';
	is $f->{more}, 2, 'the rest counted';
	};

subtest 'term offsets' => sub {
	foreach my $t ( @{ $index->{terms} } ) {
		foreach my $hit ( map { @{ $_->{hits} } } @{ $t->{files} } ) {
			next unless defined $hit->{at};
			is substr( $hit->{snippet}, $hit->{at}, length $t->{term} ),
				$t->{term}, "at points to $t->{term}";
			}
		}
	};

subtest 'jargon-allow.yml' => sub {
	my $list = YAML::PP->new( schema => ['Core'] )
		->load_file('jargon-allow.yml');
	is ref $list, 'ARRAY', 'a list' or return;
	my %seen;
	foreach my $e ( @$list ) {
		ok ref $e eq 'HASH', 'entry is a mapping' or next;
		is_deeply [ sort keys %$e ], [qw(term why)], 'term and why';
		ok defined $e->{$_} && ! ref $e->{$_} && length $e->{$_},
			"$_ is a string" for qw(term why);
		ok ! $seen{ $e->{term} // '' }++, "$e->{term} is listed once";
		}
	};

done_testing();

sub write_file {
	my( $path, $text ) = @_;
	open my $fh, '>:encoding(UTF-8)', $path or die "$path: $!";
	print {$fh} $text;
	close $fh;
	}
