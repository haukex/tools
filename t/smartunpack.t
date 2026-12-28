#!/usr/bin/env perl
use warnings;
use strict;
use Test::More;

=head1 SYNOPSIS

Tests for F<smartunpack>.

=head1 AUTHOR, COPYRIGHT, AND LICENSE

Copyright (c) 2018-2026 Hauke Daempfling (haukex@zero-g.net)
at the Leibniz Institute of Freshwater Ecology and Inland Fisheries (IGB),
Berlin, Germany, L<http://www.igb-berlin.de/>

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but B<WITHOUT ANY WARRANTY>; without even the implied warranty of
B<MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE>. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see L<http://www.gnu.org/licenses/>.

=cut

my $VERBOSE = 0;

use Path::Class ();
use FindBin;
use IPC::Run3::Shell qw/:FATAL :run/;
use File::Spec::Functions qw/catfile/;

use Archive::Zip qw/AZ_OK/;
use Archive::Tar; # handles gzip and bzip2
use File::Copy qw/move/;

my $uut = Path::Class::Dir->new($FindBin::Bin)->parent
	->file('scripts','smartunpack')->stringify;

my $tempdir = Path::Class::tempdir(TMPDIR=>1,
	TEMPLATE=>'smartunpack_tests_XXXXXXXXXX', CLEANUP=>1);

my $SEP = catfile('','');

my $_cur_targ; # ugly global var hack
sub dotest {
	my ($arcf,$exp,$args) = @_;
	$args ||= [];
	@$exp = sort @$exp;
	my $targ;
	#TODO Later: The following doesn't check STDOUT
	if (grep {$_ eq '--recursive' || $_ eq '-r'} @$args) { # meh
		$targ = $arcf;
		run $^X, $uut, $VERBOSE?'-v':'-q', @$args, $arcf, {show_cmd=>$VERBOSE,fail_on_stderr=>1};
	}
	else {
		$targ = Path::Class::tempdir(DIR=>$tempdir,
			TEMPLATE=>'su_test_target_XXXXXXXXXX',CLEANUP=>1);
		run $^X, $uut, $VERBOSE?'-v':'-q', @$args, $arcf, $targ, {show_cmd=>$VERBOSE,fail_on_stderr=>1};
	}
	$_cur_targ = $targ;
	my @got;
	$targ->recurse( callback => sub {
			my $found = shift;
			return if $found eq $targ;
			my $name = $found->relative($targ)->stringify;
			$name .= $SEP if $found->is_dir;
			push @got, $name;
		} );
	@got = sort @got;
	return( is_deeply \@got, $exp, $arcf->basename or diag explain \@got );
}

{
	my $f = $tempdir->file('justplainfiles.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foo!', 'foo.txt');
	$zip->addString('Bar!', 'bar.txt');
	$zip->addString('Quz!', 'quz.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'justplainfiles'.$SEP, catfile('justplainfiles','foo.txt'),
		catfile('justplainfiles','bar.txt'), catfile('justplainfiles','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('oneplainfile.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foobar!', 'foo.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'oneplainfile'.$SEP, catfile('oneplainfile','foo.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('onedirsamename.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foo!', 'onedirsamename/foo.txt');
	$zip->addString('Bar!', 'onedirsamename/bar.txt');
	$zip->addString('Quz!', 'onedirsamename/quz.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'onedirsamename'.$SEP, catfile('onedirsamename','foo.txt'),
		catfile('onedirsamename','bar.txt'), catfile('onedirsamename','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('onedirlongername.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foo!', 'onedirlongername-blah/foo.txt');
	$zip->addString('Bar!', 'onedirlongername-blah/bar.txt');
	$zip->addString('Quz!', 'onedirlongername-blah/quz.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'onedirlongername-blah'.$SEP, catfile('onedirlongername-blah','foo.txt'),
		catfile('onedirlongername-blah','bar.txt'), catfile('onedirlongername-blah','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('onedirshortername-blah.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foo!', 'onedirshortername/foo.txt');
	$zip->addString('Bar!', 'onedirshortername/bar.txt');
	$zip->addString('Quz!', 'onedirshortername/quz.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'onedirshortername-blah'.$SEP, catfile('onedirshortername-blah','foo.txt'),
		catfile('onedirshortername-blah','bar.txt'), catfile('onedirshortername-blah','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('onedirdifferentname.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foo!', 'hellooneworld/foo.txt');
	$zip->addString('Bar!', 'hellooneworld/bar.txt');
	$zip->addString('Quz!', 'hellooneworld/quz.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'onedirdifferentname'.$SEP, catfile('onedirdifferentname','foo.txt'),
		catfile('onedirdifferentname','bar.txt'), catfile('onedirdifferentname','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('testtgz.tar.gz');
	my $tar = Archive::Tar->new();
	$tar->add_data('foo.txt', 'Foo!');
	$tar->add_data('bar.txt', 'Bar!');
	$tar->add_data('quz.txt', 'Quz!');
	$tar->write("$f", COMPRESS_GZIP, 'testtgz') or die "tar error: ".$tar->error;
	my @exp = ( 'testtgz'.$SEP, catfile('testtgz','foo.txt'),
		catfile('testtgz','bar.txt'), catfile('testtgz','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('testtbz2.tar.bz2');
	my $tar = Archive::Tar->new();
	$tar->add_data('foo.txt', 'Foo!');
	$tar->add_data('bar.txt', 'Bar!');
	$tar->add_data('quz.txt', 'Quz!');
	$tar->write("$f", COMPRESS_BZIP, 'testtbz2') or die "tar error: ".$tar->error;
	my @exp = ( 'testtbz2'.$SEP, catfile('testtbz2','foo.txt'),
		catfile('testtbz2','bar.txt'), catfile('testtbz2','quz.txt') );
	dotest($f,\@exp);
}

{
	my $f = $tempdir->file('test7z.7z');

	my $tmpwork = Path::Class::tempdir(CLEANUP=>1);
	my $thedir = $tmpwork->subdir('test7z');
	$thedir->mkpath(0);
	$thedir->file('foo.txt')->spew('Foo!');
	$thedir->file('bar.txt')->spew('Bar!');
	$thedir->file('quz.txt')->spew('Quz!');
	chdir($tmpwork) or die "chdir $tmpwork: $!";
	my $dummy = run '7z', 'a', $f, 'test7z', {fail_on_stderr=>1};

	my @exp = ( 'test7z'.$SEP, catfile('test7z','foo.txt'),
		catfile('test7z','bar.txt'), catfile('test7z','quz.txt') );
	dotest($f,\@exp);
}

{
	my $recur = Path::Class::tempdir(DIR=>$tempdir,
		TEMPLATE=>'recurse_test_XXXXXXXXXX',CLEANUP=>1);
	$recur->file('one.txt')->spew('111');
	$recur->subdir('two')->mkpath(0);
	$recur->subdir('two')->file('three.txt')->spew('222');

	my $inner = $tempdir->file('recur_inner.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('111111', 'eleven.txt');
	$zip->addString('121212', 'twelve.txt');
	$zip->writeToFileNamed("$inner")==AZ_OK or die "zip error";

	my $f1 = $recur->file('four.zip');
	my $zip1 = Archive::Zip->new();
	$zip1->addString('555', 'five.txt');
	$zip1->addString('666', 'four/six.txt');
	$zip1->addString('777', 'four/seven.txt');
	$zip1->writeToFileNamed("$f1")==AZ_OK or die "zip error";

	my $f2 = $recur->subdir('two')->file('eight.zip');
	my $zip2 = Archive::Zip->new();
	$zip2->addString('999', 'eight/nine.txt');
	$zip2->addFile("$inner", 'eight/ten.zip');
	$zip2->writeToFileNamed("$f2")==AZ_OK or die "zip error";

	my @exp = ( catfile('one.txt'), 'two'.$SEP, catfile('two','three.txt'),
		catfile('four.zip'), 'four'.$SEP, catfile('four','five.txt'),
		catfile('four','four').$SEP, catfile('four','four','six.txt'),
		catfile('four','four','seven.txt'), catfile('two','eight.zip'),
		catfile('two','eight').$SEP, catfile('two','eight','nine.txt'),
		catfile('two','eight','ten.zip'), catfile('two','eight','ten').$SEP,
		catfile('two','eight','ten','eleven.txt'), catfile('two','eight','ten','twelve.txt') );

	dotest($recur,\@exp,['--recursive']);
}

{
	my $f = $tempdir->file('verifyme.zip');
	my $zip = Archive::Zip->new();
	$zip->addString('Foo!', 'verifyme/foo.txt');
	$zip->addString(join("\n", 1..10), 'verifyme/bar.txt');
	$zip->addString('Quz!', 'verifyme/quz.txt');
	$zip->writeToFileNamed("$f")==AZ_OK or die "zip error";
	my @exp = ( 'verifyme'.$SEP, catfile('verifyme','foo.txt'),
		catfile('verifyme','bar.txt'), catfile('verifyme','quz.txt') );
	dotest($f,\@exp);
	my $targ = $_cur_targ->subdir('verifyme');

	run $^X, $uut, '--verify', $VERBOSE?'-v':'-q', $f, $targ, {show_cmd=>$VERBOSE,fail_on_stderr=>1};
	is $?, 0, '--verify ok';

	# if the archive is in the target dir, it should be ignored
	my $f2 = $targ->file($f->basename);
	move("$f","$f2") or die "mv $f $f2: $!";
	run $^X, $uut, '--verify', $VERBOSE?'-v':'-q', $f2, $targ, {show_cmd=>$VERBOSE,fail_on_stderr=>1};
	is $?, 0, '--verify ok (same dir)';

	$targ->file('bar.txt')->spew(join("\n", 1..5,"X",6..10));
	$targ->file('quz.txt')->remove;
	chmod 0500, $targ->parent or warn "chmod ".$targ->parent.": $!\n";
	note "Expect some diff output here:";
	run $^X, $uut, '-c', $VERBOSE?'-v':'-q', $f2, $targ,
		{allow_exit=>[0,1], show_cmd=>$VERBOSE, fail_on_stderr=>1};
	is $?, 256, '--verify fails ok';
}

done_testing;
