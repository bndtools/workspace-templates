use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use FindBin;
use IPC::Open3;
use Symbol qw(gensym);

my $dir = tempdir(CLEANUP => 1);
my $java_bin = $ENV{JAVA_HOME} ? "$ENV{JAVA_HOME}/bin/" : '';
my $source = "$FindBin::Bin/../../eclipse-apps/swtbot-tests/"
  . "example.rcp.app.ui.swtbot.tests/src/example/rcp/app/ui/swtbot/tests/DemoSteps.java";

sub execute {
  my (@command) = @_;
  my $error = gensym;
  my $pid = open3(undef, my $out, $error, @command);
  local $/;
  my $message = (<$out> // '') . (<$error> // '');
  waitpid $pid, 0;
  return ($? >> 8, $message);
}

my ($rc, $message) = execute("${java_bin}javac", '-d', $dir,
  $source, "$FindBin::Bin/DemoStepsTest.java");
is($rc, 0, "demo helper compiles without SWT or desktop dependencies: $message");
SKIP: {
  skip 'helper compilation failed', 1 unless $rc == 0;
  ($rc, $message) = execute("${java_bin}java", '-cp', $dir,
    'example.rcp.app.ui.swtbot.tests.DemoStepsTest', $dir);
  is($rc, 0, "ordinary timing, demo holds, completion and failures validated: $message");
}
done_testing;
