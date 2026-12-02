use strict;
use warnings;
use Test::More;
use JSON::PP;

{
    package Tagged::Values;
    our @freeze;
    sub FREEZE { map { ref eq q{CODE} ? $_->() : $_ } @freeze }
    sub THAW { my ($class, $format, @values) = @_; bless [@values], $class }
}

my $json = JSON::PP->new->allow_tags->canonical;
my $obj = bless {}, 'Tagged::Values';

# FREEZE results are encoded like array elements
{
    local @Tagged::Values::freeze = ('text', 'a "b" [c]', undef, 3, [1, {a => 1}]);
    my $enc = $json->encode([$obj]);
    is $enc, '[("Tagged::Values")["text","a \"b\" [c]",null,3,[1,{"a":1}]]]',
        'FREEZE results are encoded as JSON values';
    is_deeply $json->decode($enc),
        [bless(['text', 'a "b" [c]', undef, 3, [1, {a => 1}]], 'Tagged::Values')],
        'the encoded tag round-trips';
}

{
    local @Tagged::Values::freeze = ();
    is $json->encode([$obj]), '[("Tagged::Values")[]]', 'an empty FREEZE result';
}

{
    local @Tagged::Values::freeze = (sub { bless {}, q{Tagged::Values} }); # a new object every time
    my $enc = eval { $json->encode($obj) };
    like $@, qr/maximum nesting/, 'nested tagged values are charged against max_depth';
}

{
    local @Tagged::Values::freeze = ("a\x{263a}");
    is $json->ascii->encode($obj), '("Tagged::Values")["a\u263a"]', 'strings follow the encoder settings';
}

{
    my $class = 'Tagged"Values';
    no strict 'refs';
    *{"${class}::FREEZE"} = sub { () };
    is $json->encode(bless {}, $class), '("Tagged\"Values")[]', 'the class name is escaped';
}

done_testing;
