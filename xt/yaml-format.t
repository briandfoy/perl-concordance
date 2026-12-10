use strict;
use warnings;

use File::Spec;
use Test::More;
use YAML::PP;
use YAML::XS ();

my $file = 'files.yml';

my %required  = map { $_ => 1 } qw(name origin vcs summary);
my %allowed   = map { $_ => 1 } keys %required,
	qw(made_by read_by related notes location);
my %origins   = map { $_ => 1 } qw(hand-written generated either);
my %vcs       = map { $_ => 1 } qw(tracked ignored varies);
my %made_keys = map { $_ => 1 } qw(tool file command docs);
my @dirs      = qw(lib/ t/ xt/ bin/ script/ inc/ _build/ blib/
	local/ .build/ cover_db/ nytprof/);

ok -e $file, "$file exists" or BAIL_OUT("no $file");

subtest 'YAML::XS' => sub {
	my $xs = eval { YAML::XS::LoadFile($file) };
	ok defined $xs, "$file loads with YAML::XS" or diag $@;
	is ref $xs, 'ARRAY', 'YAML::XS sees a top-level list';
	};

subtest 'YAML linter' => sub {
	my %command = (
		ryl      => [ 'check', '--format', 'parsable' ],
		yamllint => [ '--format', 'parsable' ],
		);

	my( $linter, $path );
	LINTER: foreach my $name ( qw(ryl yamllint) ) {
		( $path ) = grep { -x }
			map { File::Spec->catfile( $_, $name ) } File::Spec->path;
		if( $path ) { $linter = $name; last LINTER }
		}
	ok $linter, 'ryl or yamllint is installed' or return;

	open my $fh, '-|', $path, @{ $command{$linter} }, $file
		or BAIL_OUT("cannot run $linter: $!");
	my @out = <$fh>;
	close $fh;
	is $? >> 8, 0, "$file passes $linter" or diag @out;
	};

my $data = eval {
	YAML::PP->new( schema => ['Core'] )->load_file($file)
	};
ok defined $data, "$file loads" or BAIL_OUT("cannot load: $@");
is ref $data, 'ARRAY', 'top level is a list' or BAIL_OUT('not a list');
ok scalar @$data, 'list is not empty';

sub is_string { defined $_[0] && ! ref $_[0] && length $_[0] }

my %names;
foreach my $i ( 0 .. $#$data ) {
	my $e = $data->[$i];
	my $label = "entry $i";
	unless( ref $e eq 'HASH' ) { fail "$label is a mapping"; next }
	$label = "entry $i ($e->{name})" if is_string( $e->{name} );

	subtest $label => sub {
		ok exists $e->{$_}, "has $_" for sort keys %required;
		ok $allowed{$_}, "known field $_" for sort keys %$e;

		ok is_string( $e->{$_} ), "$_ is a string"
			for grep { exists $e->{$_} } qw(name origin vcs summary notes);

		ok $origins{ $e->{origin} // '' }, 'origin is allowed';
		ok $vcs{ $e->{vcs} // '' },        'vcs is allowed';
		ok is_string( $e->{notes} ), 'vcs varies has notes'
			if ( $e->{vcs} // '' ) eq 'varies';

		if( is_string( $e->{summary} ) ) {
			my $n = () = $e->{summary} =~ /[.!?](?:\s|\z)/g;
			ok $n >= 1 && $n <= 2, 'summary is one or two sentences';
			}

		my $origin = $e->{origin} // '';
		if( $origin eq 'generated' or $origin eq 'either' ) {
			ok exists $e->{made_by}, 'generated entry has made_by';
			}
		if( exists $e->{made_by} ) {
			my $m = $e->{made_by};
			ok ref $m eq 'ARRAY' && @$m, 'made_by is a non-empty list'
				or return;
			foreach my $item ( @$m ) {
				ok ref $item eq 'HASH', 'made_by item is a mapping'
					or next;
				ok is_string( $item->{tool} ), 'made_by item has tool';
				ok $made_keys{$_}, "made_by field $_ is known"
					for sort keys %$item;
				ok is_string( $item->{$_} ), "made_by $_ is a string"
					for sort keys %$item;
				like $item->{docs}, qr{\Ahttps://}, 'docs is an https URL'
					if exists $item->{docs};
				}
			}

		foreach my $key ( qw(read_by related) ) {
			next unless exists $e->{$key};
			ok ref $e->{$key} eq 'ARRAY', "$key is a list" or next;
			ok is_string($_), "$key item is a string"
				for @{ $e->{$key} };
			}
		};

	$names{ $e->{name} }++ if is_string( $e->{name} );
	}

subtest 'names' => sub {
	my @dupes = grep { $names{$_} > 1 } sort keys %names;
	is_deeply \@dupes, [], 'no duplicate names';

	foreach my $dir ( @dirs ) {
		( my $bare = $dir ) =~ s{/\z}{};
		ok ! exists $names{$bare}, "$bare is written as $dir";
		}

	my @names  = map { $_->{name} } grep { ref eq 'HASH' } @$data;
	my @sorted = sort { lc $a cmp lc $b } @names;
	is_deeply \@names, \@sorted, 'entries are sorted by lc name';
	};

subtest 'related' => sub {
	foreach my $e ( grep { ref eq 'HASH' } @$data ) {
		next unless ref $e->{related} eq 'ARRAY';
		ok exists $names{$_}, "$e->{name} related $_ exists"
			for grep { is_string($_) } @{ $e->{related} };
		}
	pass 'related checked';
	};

done_testing();
