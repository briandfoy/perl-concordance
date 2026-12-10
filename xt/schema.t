use strict;
use warnings;

use Data::Rx;
use File::Spec;
use Test::More;
use YAML::PP;

my $yaml = YAML::PP->new( schema => ['Core'] );
my $rx   = Data::Rx->new;

my %bad = (
	'environment.yml' => [
		[ 'missing language' => { name => 'X', summary => 'S.' } ],
		[ 'unknown language' =>
			{ name => 'X', summary => 'S.', language => ['cobol'] } ],
		[ 'empty language list' =>
			{ name => 'X', summary => 'S.', language => [] } ],
		[ 'unknown field' =>
			{ name => 'X', summary => 'S.', language => ['perl'], foo => 1 } ],
		[ 'read_by not a list' =>
			{ name => 'X', summary => 'S.', language => ['perl'], read_by => 'perl' } ],
		],
	'files.yml' => [
		[ 'missing vcs' =>
			{ name => 'X', origin => 'generated', summary => 'S.' } ],
		[ 'unknown origin' =>
			{ name => 'X', origin => 'magic', vcs => 'tracked', summary => 'S.' } ],
		[ 'unknown vcs' =>
			{ name => 'X', origin => 'either', vcs => 'maybe', summary => 'S.' } ],
		[ 'made_by item without tool' =>
			{ name => 'X', origin => 'generated', vcs => 'ignored',
			  summary => 'S.', made_by => [ { file => 'Makefile.PL' } ] } ],
		[ 'made_by item with unknown field' =>
			{ name => 'X', origin => 'generated', vcs => 'ignored',
			  summary => 'S.', made_by => [ { tool => 'T', how => 'x' } ] } ],
		[ 'empty made_by' =>
			{ name => 'X', origin => 'generated', vcs => 'ignored',
			  summary => 'S.', made_by => [] } ],
		],
	);

foreach my $data_file ( sort keys %bad ) {
	( my $base = $data_file ) =~ s/\.yml\z//;
	my $schema_file = File::Spec->catfile( 'schema', "$base.rx.yml" );

	subtest $data_file => sub {
		ok -e $schema_file, "$schema_file exists" or return;

		my $schema = eval { $rx->make_schema( $yaml->load_file($schema_file) ) };
		ok defined $schema, "$schema_file is a valid Rx schema"
			or do { diag $@; return };

		foreach my $case ( @{ $bad{$data_file} } ) {
			my( $label, $entry ) = @$case;
			ok ! $schema->check($entry), "rejects $label";
			}

		my $entries = $yaml->load_file($data_file);
		is ref $entries, 'ARRAY', "$data_file is a list" or return;

		my $failures = 0;
		foreach my $i ( 0 .. $#$entries ) {
			my $e = $entries->[$i];
			next if eval { $schema->assert_valid($e); 1 };
			$failures++;
			my $name = ref $e eq 'HASH' ? $e->{name} // '?' : '?';
			diag "entry $i ($name): $@";
			}
		is $failures, 0, "every entry in $data_file matches $schema_file";
		};
	}

done_testing();
