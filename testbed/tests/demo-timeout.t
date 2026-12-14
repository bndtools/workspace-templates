use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use FindBin;
use IPC::Open3;
use Symbol qw(gensym);

my $bash = $ENV{BASH} || 'bash';
my $common = "$FindBin::Bin/../lib/common.sh";
my $dir = tempdir(CLEANUP => 1);

sub supervise {
  my ($script) = @_;
  my $error = gensym;
  my $pid = open3(undef, my $out, $error, $bash, '-c', $script, 'test', $common, $dir);
  local $/;
  my $message = (<$out> // '') . (<$error> // '');
  waitpid $pid, 0;
  return ($? >> 8, $message);
}

my ($rc, $message) = supervise(<<'BASH');
set -euo pipefail
source "$1"
rc=0
run_with_timeout 5 "$2/exit.log" "$2" bash -c 'exit 7' || rc=$?
[[ "$rc" == 7 ]]
[[ -z "$(jobs -pr)" ]]
run_with_timeout 5 "$2/probe.log" "$2" --probe true -- sleep 1
[[ "$RUN_PROBE_OK" == 1 ]]
[[ -z "$(jobs -pr)" ]]
BASH
is($rc, 0, "exit status, probe and silent-stdin cleanup preserved: $message");

($rc, $message) = supervise(<<'BASH');
set -euo pipefail
source "$1"
rc=0
run_with_timeout 1 "$2/timeout.log" "$2" bash -c 'sleep 30 & wait' || rc=$?
[[ "$rc" == 124 ]]
[[ -z "$(jobs -pr)" ]]
BASH
is($rc, 0, "timeout terminates owned process tree and stdin helper: $message");

($rc, $message) = supervise(<<'BASH');
set -euo pipefail
source "$1"
DEMO=1
(sleep 1; kill -TERM "$$") &
sender=$!
rc=0
run_with_timeout 30 "$2/cancel.log" "$2" bash -c 'sleep 30 & wait' || rc=$?
wait "$sender"
[[ "$rc" == 143 ]]
[[ -z "$(trap -p INT TERM)" ]]
[[ -z "$(jobs -pr)" ]]
BASH
is($rc, 0, "demo cancellation cleans up and reports interruption: $message");
done_testing;
