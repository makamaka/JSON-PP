use strict;
use warnings;
use Test::More;
use IPC::Open3;
use Symbol qw(gensym);

sub run_cli {
    my ($input, @args) = @_;
    my $err = gensym;
    my $pid = open3(my $in, my $out, $err, $^X, '-Ilib', 'bin/json_pp', @args);
    print {$in} $input;
    close $in;
    local $/;
    my $stdout = <$out>;
    my $stderr = <$err>;
    waitpid($pid, 0);
    return ($? >> 8, $stdout, $stderr);
}

my ($status, $out, $err) = run_cli('', '-json_opt', 'bogus');
ok $status, 'invalid option fails';
like $err, qr/'bogus' is not a valid json option/, 'names the option';

($status, $out, $err) = run_cli('', '-f', 'json', '-t', 'bogus');
ok $status, 'invalid target fails';
like $err, qr/bogus: not a valid toformat/, 'names the output format';

my $input = '{"b":1,"a":2,"c":3,"d":4,"e":5,"f":6}';
($status, $out) = run_cli($input);
is $status, 0, 'default succeeds';
is_deeply [ $out =~ /"([a-f])"\s*:/g ], [qw(a b c d e f)], 'pretty sorts keys by default';

for my $seed (1 .. 4) {
    local $ENV{PERL_HASH_SEED} = $seed;
    local $ENV{PERL_PERTURB_KEYS} = 0;
    ($status, $out) = run_cli('{"a":1}', '-json_opt', 'pretty,space_before=0');
    like $out, qr/"a": 1/, 'space_before overrides pretty';
    ($status, $out) = run_cli('{"a":1}', '-json_opt', 'space_before=0,pretty');
    like $out, qr/"a" : 1/, 'pretty overrides space_before';
    next if $] < 5.018;
    my (undef, $plain) = run_cli($input, '-json_opt', 'canonical=0');
    my (undef, $pretty) = run_cli($input, '-json_opt', 'pretty,canonical=0');
    is_deeply [ $pretty =~ /"([a-f])"\s*:/g ], [ $plain =~ /"([a-f])"\s*:/g ],
        'pretty respects explicit canonical=0';
}

done_testing;
