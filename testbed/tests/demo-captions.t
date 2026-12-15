use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use FindBin;
use IPC::Open3;
use Symbol qw(gensym);

my $script = "$FindBin::Bin/../lib/demo-captions.pl";
my $dir = tempdir(CLEANUP => 1);
my $events = "$dir/events.tsv";

sub write_events {
  my ($body) = @_;
  open my $fh, '>', $events or die $!;
  print $fh "elapsed_ms\tkind\tstep\ttext\n", $body;
  close $fh or die $!;
}

sub convert {
  my ($name, @extra) = @_;
  my $error = gensym;
  my $pid = open3(undef, my $out, $error, $^X, $script,
    '--events', $events, '--output-dir', "$dir/$name",
    '--sync-step', 'select-1', '--sync-at', '5', '--duration', '15', @extra);
  local $/;
  my $stdout = <$out> // '';
  my $stderr = <$error> // '';
  waitpid $pid, 0;
  return ($? >> 8, $stdout . $stderr);
}

sub read_file {
  open my $fh, '<', shift or die $!;
  local $/;
  return <$fh>;
}

my $valid = "0\tstart\twindow\tShow the app.\n"
  . "1000\tend\twindow\tShow the app.\n"
  . "1000\tstart\tselect-1\tSelect item 1.\n"
  . "2000\tend\tselect-1\tSelect item 1.\n"
  . "2000\tcomplete\tlifecycle\tAssertions passed.\n";
write_events($valid);
my ($rc, $message) = convert('valid');
is($rc, 0, "valid completed events convert: $message");
is(read_file("$dir/valid/captions.srt"),
  "1\n00:00:04,000 --> 00:00:05,000\nShow the app.\n\n"
  . "2\n00:00:05,000 --> 00:00:06,000\nSelect item 1.\n\n",
  'SRT uses measured sync offset and exact non-overlapping intervals');
like(read_file("$dir/valid/captions.vtt"),
  qr/\AWEBVTT\n\n1\n00:00:04\.000 --> 00:00:05\.000\n/,
  'WebVTT has correct header and timestamp syntax');
like(read_file("$dir/valid/timing.tsv"), qr/offset_ms\t4000\n/,
  'alignment metadata retained');
($rc, $message) = convert('valid');
isnt($rc, 0, 'existing subtitles are not overwritten');

write_events($valid =~ s/complete/aborted/r);
($rc, $message) = convert('aborted');
isnt($rc, 0, 'failed or interrupted demo is rejected');
ok(!-e "$dir/aborted/captions.srt", 'failure produces no success-shaped subtitles');

write_events($valid =~ s/2000\tcomplete.*\n//r);
($rc, $message) = convert('incomplete');
isnt($rc, 0, 'missing completion is rejected');

write_events($valid);
($rc, $message) = convert('negative', '--sync-at', '0');
isnt($rc, 0, 'alignment that clips the first cue is rejected');
($rc, $message) = convert('short', '--duration', '5.5');
isnt($rc, 0, 'cues extending beyond the movie are rejected');
($rc, $message) = convert('missing-anchor', '--sync-step', 'missing');
isnt($rc, 0, 'unknown synchronization step is rejected');
($rc, $message) = convert('invalid', '--duration', 'NaN');
isnt($rc, 0, 'invalid numeric arguments are rejected');

write_events($valid =~ s/1000\tend/9999\tend/r);
($rc, $message) = convert('unordered');
isnt($rc, 0, 'non-monotonic events are rejected');
write_events($valid =~ s/1000\tend\twindow/1000\tend\tother/r);
($rc, $message) = convert('mismatched');
isnt($rc, 0, 'mismatched cue boundaries are rejected');
done_testing;
