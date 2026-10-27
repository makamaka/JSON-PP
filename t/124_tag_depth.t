use strict;
use warnings;
use Test::More;
use JSON::PP;

{
    package Tagged::Values;
    sub THAW { my ($class, $format, @values) = @_; bless \@values, $class }
}

my $json = JSON::PP->new->allow_tags;
is_deeply $json->decode('("Tagged::Values")[1,"text"]'),
    bless([1, 'text'], 'Tagged::Values'), 'tagged values still decode';

my $nested = '("Tagged::Values")[("Tagged::Values")[1]]';
is_deeply $json->max_depth(2)->decode($nested),
    bless([bless([1], 'Tagged::Values')], 'Tagged::Values'),
    'a tag costs no level beyond its argument array';
eval { $json->max_depth(1)->decode($nested) };
like $@, qr/maximum nesting/, 'tag argument arrays still obey max_depth';

$json->max_depth(32);
eval { $json->decode('(' x 33) };
like $@, qr/maximum nesting/, 'nested tag names are charged against max_depth';
eval { $json->decode('("Tagged::Values")' x 33) };
like $@, qr/maximum nesting/, 'nested tag values are charged against max_depth';

done_testing;
