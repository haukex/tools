# cpanm --installdeps .
# This is a recommended dependency of Shell::Tools::Extra that we need to install explicitly:
requires 'IPC::Run3::Shell', '>= 0.58';
requires 'Shell::Tools::Extra', '>= 0.04';

on test => sub {
	requires 'App::Prove';
	requires 'Test::More';
	requires 'Test::Perl::Critic', '>= 1.04';
	requires 'Test::Pod', '>= 1.52';
};
