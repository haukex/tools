#!/usr/bin/env perl
use warnings;
use strict;
use FindBin;
use File::Spec::Functions qw/catfile catdir updir/;
use Test::More;
use Test::Perl::Critic
	-profile=>catfile($FindBin::Bin,'perlcriticrc'),
	-verbose=>9, -exclude => [];
use Test::Pod;

my $SCRIPTS = catdir($FindBin::Bin, updir, 'scripts');
my @scripts = (
    catfile($FindBin::Bin, $FindBin::Script),
    catfile($SCRIPTS, 'follow'),
    catfile($SCRIPTS, 'shrink'),
    catfile($SCRIPTS, 'enctool'),
    catfile($FindBin::Bin, 'enctool.t'),
    catfile($SCRIPTS, 'relink'),
    catfile($FindBin::Bin, 'relink.t'),
    catfile($SCRIPTS, 'smartunpack'),
    catfile($FindBin::Bin, 'smartunpack.t'),
    catfile($SCRIPTS, 'csvmerge'),
    catfile($FindBin::Bin, 'csvmerge.t'),
    catfile($SCRIPTS, 'asciitable'),
);
for my $script (@scripts) {
    is system($^X, '-c', $script), 0, "$script syntax";
    critic_ok($script);
    pod_file_ok($script);
}

done_testing;
