use strict;
use warnings;
use Test::More;
use FindBin;
use IPC::Open3;
use Symbol qw(gensym);

my $runner = "$FindBin::Bin/../testbed.sh";
my $bash = $ENV{BASH} || 'bash';
local $ENV{OSTYPE} = 'darwin';

sub invoke {
  my (@args) = @_;
  my $error = gensym;
  my $pid = open3(undef, my $out, $error, $bash, $runner, @args);
  local $/;
  my $message = (<$out> // '') . (<$error> // '');
  waitpid $pid, 0;
  return ($? >> 8, $message);
}

for my $case (
  [['--demo'], qr/requires exactly --fragment/],
  [['--demo', '--fragment', 'demo-webapp'], qr/requires exactly --fragment/],
  [['--demo-step-seconds', '4'], qr/require --demo/],
  [['--demo', '--fragment', 'eclipse-apps__swtbot-tests', '--skip-run'], qr/cannot be combined/],
  [['--demo', '--fragment', 'eclipse-apps__swtbot-tests', '--all-in-one'], qr/cannot be combined/],
  [['--demo', '--fragment', 'eclipse-apps__swtbot-tests', '--demo-step-seconds', '0'], qr/integer from 1 to 60/],
  [['--demo', '--fragment', 'eclipse-apps__swtbot-tests', '--demo-step-seconds', '04'], qr/integer from 1 to 60/],
  [['--demo', '--fragment', 'eclipse-apps__swtbot-tests', '--demo-record', 'native'], qr/manual or none/],
  [['--demo', '--fragment', 'eclipse-apps__swtbot-tests'], qr/requires an interactive terminal/],
  [['--demo-record'], qr/missing value/],
  [['--run-timeout', '0'], qr/positive integer/],
) {
  my ($rc, $message) = invoke(@{$case->[0]});
  is($rc, 2, 'invalid options fail before fetching dependencies');
  like($message, $case->[1], 'failure explains the invalid option');
}
done_testing;
