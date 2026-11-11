#!/usr/bin/env perl

# inspired & simplified from https://github.com/Morantron/tmux-fingers

use strict;
use warnings;
use Cwd qw(abs_path);

$| = 1;

my $SELF = abs_path($0);

# Hint letters, best keys first (qwerty); 'q' is left out as it cancels.
my @ALPHABET = split //, 'asdfwerzxcvjklmiuopghtybn';

# Mid-tone 256-colour highlights, readable on light and dark backgrounds
# (no yellows or pale tones). Cycled per distinct match text.
my @COLOURS = (33, 160, 166, 36, 127, 98, 130, 168);

my %PATTERNS = (
    ip     => '\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}',
    uuid   => '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
    sha    => '[0-9a-f]{7,128}',
    digit  => '[0-9]{4,}',
    url    => q{((https?://|git@|git://|ssh://|ftp://|file:///)[^\s()"']+)},
    path   => '(([.\w\-~\$@]+)?(/[.\w\-@]+)+/?)',
    hex    => '(0x[0-9a-fA-F]+)',
);

sub usage {
    print STDERR "Usage: $0 start pane-id\n";
    exit 2;
}

usage() unless @ARGV;

my $mode = shift;

if($mode eq 'start'){
    usage() unless @ARGV == 1;
    start(shift);
    exit;
}elsif($mode eq '_ui'){
    usage() unless @ARGV == 2;
    ui(@ARGV);
    exit;
}else{
    usage();
}
die;

sub tmux {
    open my $fh, '-|', 'tmux', @_ or die "tmux: $!";
    local $/;
    my $out = <$fh>;
    close $fh;
    return $out;
}

sub start {
    sub escape {
        my $s = shift;
        $s =~ s/'/'\\''/g;
        return "'$s'";
    }

    my($pane) = @_;

    my $out = tmux(
        'display-message',
        '-p',
        '-t', $pane,
        "#{window_id}\t#{pane_current_path}"
    );

    my($win, $path) = split /\t/, $out;
    chomp $path;

    die "no pane found" unless $pane =~ /^%\d+$/;
    die "no path found" unless defined $path && length $path;

    my $cmd = join ' ', escape($^X), escape($SELF), '_ui', escape($pane), escape($win);
    my @cwd = ('-c', $path);

    tmux('new-window', '-n', '[fingers]', @cwd, $cmd);
}

sub ui {
    my ($target, $orig_window) = @_;
    my $me = $ENV{TMUX_PANE};

    my $out = tmux(
        'display-message',
        '-p',
        '-t', $target,
        "#{pane_in_mode}\t#{scroll_position}\t#{pane_height}\t#{pane_current_path}"
    );
    my($in_mode, $scroll, $height, $cwd) = split /\t/, $out;

    chomp $cwd;
    $scroll = '' unless defined $scroll;

    my @capture_cmd = ('capture-pane', '-J', '-p', '-t', $target);
    push @capture_cmd, '-S', -$scroll, '-E', $height - $scroll - 1 if $in_mode && length $scroll;
    my $text = tmux(@capture_cmd);

    $text =~ s/\n\z//; # end of string trim
    my @lines = split /\n/, $text, -1; # include empty lines

    my $re = join '|', values %PATTERNS;
    $re = qr/($re)/;

    # matches: [line, start, end, text, hint], .hint added later
    my (@matches, %seen, @unique);
    my $i = 0;
    for my $line_ (@lines) {
        my $line = $line_;

        while ($line =~ /$re/g) {
            my ($s, $e) = ($-[0], $+[0]);
            next if $s == $e;

            my $t = substr($line, $s, $e - $s);
            push @unique, $t unless $seen{$t}++;
            push @matches, { line => $i, start => $s, end => $e, text => $t };
        }
        $i++;
    }

    my @alphabet = @ALPHABET;
    my @hints = make_n_hints(\@alphabet, scalar @unique);
    my %hint_for;
    $hint_for{$_} = shift @hints for reverse @unique;

    my %text_for;
    for my $m (@matches) {
        my $h = $hint_for{$m->{text}};
        next if length $h > length $m->{text};

        $m->{hint} = $h;
        $text_for{$h} = $m->{text};
    }

    my %by_line; # line => [match]
    push @{$by_line{$_->{line}}}, $_ for grep { $_->{hint} } @matches;

    my $reset = "\e[0m";
    my %colour_of; # text => colour esc
    for(0 .. $#unique){
        my $u = $unique[$_];
        $colour_of{$u} = "\e[38;5;" . $COLOURS[$_ % @COLOURS] . 'm';
    }
    my $hint_s = "\e[1m\e[38;5;2m"; # bold green

    system 'stty', 'raw', '-echo'; # reading single char

    my ($result, $paste);
    my $done = 0;
    my $input = '';
    my $redraw = 1;

    my $cleanup = sub {
        return if $done++;

        # jump back, then close our own window (last, as it kills us)
        tmux('select-window', '-t', $orig_window);
        tmux('select-pane', '-t', $target);
        tmux('kill-pane', '-t', $me) if $me;
    };
    $SIG{$_} = sub { $cleanup->(); exit 1 } for qw(INT TERM HUP);
    $SIG{WINCH} = sub { $redraw = 1 };

    my $render = sub {
        my @out;
        for my $i (0 .. $#lines) {
            my $line = $lines[$i];
            my ($pos, $row) = (0, $reset);

            for my $match (@{$by_line{$i} // []}) {
                next if $match->{start} < $pos;
                next if !starts_with($match->{hint}, $input);

                my $h = $match->{hint};
                $row .= substr($line, $pos, $match->{start} - $pos);
                $row .= $reset . $hint_s . $h
                      . $reset . $colour_of{$match->{text}}
                      . substr($line, $match->{start} + length $h, $match->{end} - $match->{start} - length $h)
                      . $reset;
                $pos = $match->{end};
            }
            push @out, $row . substr($line, $pos) . $reset;
        }
        my $cur_hide = "\e[?25l";
        my $cur_topleft = "\e[H";
        my $clrtoeof = "\e[J";
        print "$cur_hide$cur_topleft$clrtoeof", join("\r\n", @out);
    };

    my %alpha = map { $_ => 1 } @alphabet;
    while (1) {
        if ($redraw) { $redraw = 0; $render->() }
        my $n = sysread(STDIN, my $c, 1);
        next if !defined $n && $redraw; # SIGWINCH
        last if !$n; # EOF/err

        # esc/^C/..
        last if $c eq "\e" || $c eq "\x03" || $c eq 'q';

        # del/backspace
        if ($c eq "\x7f" || $c eq "\x08") { chop $input; $redraw = 1; next }

        my $lc = lc $c;
        next unless $alpha{$lc};

        $paste = 1 if $c ne $lc;
        $input .= $lc;

        if (exists $text_for{$input}) {
            $result = $text_for{$input};
            last
        }
        $input = '' unless grep { starts_with($_, $input) } keys %text_for;
        $redraw = 1;
    }

    if (defined $result) {
        tmux('set-buffer', '--', $result);
        if ($paste) {
            tmux('send-keys', '-t', $target, '-X', 'cancel') if $in_mode; # cancel copy mode
            tmux('paste-buffer', '-t', $target);
        }
        tmux('display-message', '-d', 1000, "Copied: \"$result\"");
    }
    $cleanup->();
}

# prefix-free hints, as short as possible
sub make_n_hints {
    my ($alpha, $n) = @_;
    my @cur = @$alpha;
    my @next;

    while (@cur + @next < $n) {
        if (!@cur) { @cur = @next; @next = () }
        my $x = pop @cur;
        push @next, map {$x . $_} @$alpha;
    }
    return (@cur, @next);
}

sub starts_with {
    my($haystack, $needle) = @_;
    return substr($haystack, 0, length $needle) eq $needle;
}
