# cpanm --installdeps .

requires 'IPC::System::Simple';  # for autodie system

# The following 5 are "recommends" dependencies of Shell::Tools::Extra,
# unfortunately we have to specify them manually here.
# https://metacpan.org/release/HAUKEX/Shell-Tools-0.04/source/Makefile.PL#L25
requires 'Try::Tiny';
requires 'Path::Class';
requires 'File::pushd';
requires 'File::Find::Rule';
requires 'IPC::Run3::Shell', '>= 0.58';
requires 'Shell::Tools::Extra', '== 0.04';

on test => sub {
	requires 'App::Prove';
	requires 'Test::More';
	requires 'Test::Perl::Critic', '>= 1.04';
	requires 'Test::Pod', '>= 1.52';
};
