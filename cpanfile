# Every module that bin/ and xt/ use, including the ones that come
# with perl, so the list is complete.

# Not in core
requires 'Data::Rx';
requires 'YAML::PP';
requires 'YAML::XS';

# In core
requires 'File::Basename';
requires 'File::Path';
requires 'File::Spec';
requires 'File::Temp';
requires 'FindBin';
requires 'Getopt::Long';
requires 'JSON::PP';
requires 'Pod::Usage';
requires 'Test::More';
