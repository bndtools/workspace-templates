#!/usr/bin/env perl
use strict;
use warnings;
use Getopt::Long qw(GetOptions);
use File::Path qw(make_path);
use Fcntl qw(O_WRONLY O_CREAT O_EXCL);

my ($events, $output, $sync_step, $sync_at, $duration, $check);
GetOptions(
  'events=s' => \$events, 'output-dir=s' => \$output,
  'sync-step=s' => \$sync_step, 'sync-at=s' => \$sync_at,
  'duration=s' => \$duration,
  'check' => \$check,
) or die "Invalid caption options\n";
die "usage: demo-captions.pl --events <events.tsv> --output-dir <dir> "
  . "--sync-step <step-id> --sync-at <movie-seconds> --duration <movie-seconds>\n"
  unless !@ARGV && defined $events && ($check || (defined $output && defined $sync_step
    && defined $sync_at && defined $duration));

sub milliseconds {
  my ($value) = @_;
  die "Invalid seconds: $value (expected 0..86400, at most 3 decimal places)\n"
    unless $value =~ /\A(?:0|[1-9][0-9]{0,4})(?:\.[0-9]{1,3})?\z/ && $value <= 86400;
  return int($value * 1000 + 0.5);
}
my $movie_ms = $check ? 0 : milliseconds($duration);
die "Movie duration must be positive\n" unless $check || $movie_ms > 0;
my $sync_ms = $check ? 0 : milliseconds($sync_at);

open my $fh, '<:encoding(UTF-8)', $events or die "Cannot read $events: $!\n";
my $header = <$fh> // '';
die "Invalid demo event header\n" unless $header eq "elapsed_ms\tkind\tstep\ttext\n";
my (@cues, $active, $anchor);
my ($previous, $completed) = (0, 0);
while (<$fh>) {
  chomp;
  my @fields = split /\t/, $_, -1;
  die "Invalid event at line $.\n" unless @fields == 4;
  my ($time, $kind, $step, $text) = @fields;
  die "Invalid event at line $.\n"
    unless $time =~ /\A[0-9]{1,12}\z/ && $time >= $previous
      && $step =~ /\A[a-z0-9-]+\z/ && length $text && $text !~ /\r/
      && !$completed;
  $previous = $time;
  if ($kind eq 'start') {
    die "Overlapping event at line $.\n" if $active;
    die "Duplicate step ID: $step\n" if grep { $_->{step} eq $step } @cues;
    $active = { start => 0 + $time, step => $step, text => $text };
    $anchor = 0 + $time if defined $sync_step && $step eq $sync_step;
  } elsif ($kind eq 'end') {
    die "Mismatched event at line $.\n"
      unless $active && $active->{step} eq $step && $active->{text} eq $text;
    $active->{end} = 0 + $time;
    push @cues, $active;
    undef $active;
  } elsif ($kind eq 'complete') {
    die "Unclosed cue at completion\n" if $active;
    $completed = 1;
  } elsif ($kind eq 'aborted') {
    die "Demo was aborted; inspect the run logs and JUnit results\n";
  } else {
    die "Unknown event kind: $kind\n";
  }
}
close $fh or die "Cannot close $events: $!\n";
die "Demo did not complete; inspect the run logs and JUnit results\n" unless $completed && @cues;
if ($check) {
  print "Completed demo events are valid\n";
  exit 0;
}
die "Synchronization step not found: $sync_step\n" unless defined $anchor;
my $offset = $sync_ms - $anchor;
for my $cue (@cues) {
  $cue->{start} += $offset;
  $cue->{end} += $offset;
  die "Cue $cue->{step} falls outside the movie; check synchronization and duration\n"
    if $cue->{start} < 0 || $cue->{end} > $movie_ms;
}
@cues = grep { $_->{end} > $_->{start} } @cues;
die "No non-empty caption intervals\n" unless @cues;

sub timestamp {
  my ($ms, $separator) = @_;
  return sprintf('%02d:%02d:%02d%s%03d',
    int($ms / 3600000), int($ms / 60000) % 60, int($ms / 1000) % 60,
    $separator, $ms % 1000);
}
my ($srt, $vtt) = ('', "WEBVTT\n\n");
for my $i (0 .. $#cues) {
  my $cue = $cues[$i];
  # Subtitle renderers interpret markup, so escape caption text before rendering.
  my $text = $cue->{text};
  $text =~ s/&/&amp;/g;
  $text =~ s/</&lt;/g;
  $text =~ s/>/&gt;/g;
  for my $format (['srt', ',', \$srt], ['vtt', '.', \$vtt]) {
    ${$format->[2]} .= ($i + 1) . "\n" . timestamp($cue->{start}, $format->[1])
      . " --> " . timestamp($cue->{end}, $format->[1]) . "\n$text\n\n";
  }
}
my %files = (
  'captions.srt' => $srt, 'captions.vtt' => $vtt,
  'timing.tsv' => "sync_step\t$sync_step\nsync_movie_ms\t$sync_ms\n"
    . "sync_event_ms\t$anchor\noffset_ms\t$offset\nmovie_duration_ms\t$movie_ms\n",
);
for my $name (keys %files) {
  die "Refusing to overwrite $output/$name\n" if -e "$output/$name";
}
make_path($output);
for my $name (sort keys %files) {
  sysopen my $out, "$output/$name", O_WRONLY | O_CREAT | O_EXCL
    or die "Cannot create $output/$name: $!\n";
  binmode $out, ':encoding(UTF-8)' or die "Cannot encode $name: $!\n";
  print {$out} $files{$name} or die "Cannot write $name: $!\n";
  close $out or die "Cannot close $name: $!\n";
}
print "Wrote " . scalar(@cues) . " synchronized captions to $output\n";
