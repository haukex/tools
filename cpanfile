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

requires 'Archive::Extract', '>= 0.90';
requires 'Archive::Zip', '>= 1.68';
requires 'String::LCSS', '>= 1.00';
requires 'Text::CleanFragment', '>= 0.08';

requires 'Data::Compare', '>= 1.29';
requires 'Data::Dump', '>= 1.28';
requires 'Text::CSV', '>= 2.06';
requires 'Text::CSV_XS', '>= 1.65';

on test => sub {
	requires 'App::Prove';
	requires 'Test::More';
	requires 'Test::Perl::Critic', '>= 1.04';
	requires 'Test::Pod', '>= 1.52';
};
