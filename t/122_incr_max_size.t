use strict;
use warnings;
use Test::More;
use JSON::PP;

# void context only appends, as in JSON::XS; the next parsing call checks max_size
{
    my $json = JSON::PP->new->max_size(1024);
    $json->incr_parse('"');
    eval { $json->incr_parse('a' x 65536) };
    is $@, '', 'void context does not check max_size';
    eval { my $value = $json->incr_parse };
    like $@, qr/65537 bytes size, but max_size is set to 1024/, 'the next scalar call enforces max_size';
    $json->incr_reset;
    is_deeply scalar $json->incr_parse('[]'), [], 'incr_reset recovers';
}

# a complete text is still measured on its own
{
    my $json = JSON::PP->new->max_size(5);
    eval { my @values = $json->incr_parse('[12345]') };
    like $@, qr/7 bytes size, but max_size is set to 5/, 'an oversized complete text is rejected';
}

done_testing;
