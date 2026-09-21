#!perl
use 5.006;
use strict;
use warnings;

use Test::More;
use Moose::Util qw(apply_all_roles);

use Perl::LanguageServer;
use Perl::LanguageServer::Req;
use Perl::LanguageServer::Workspace;

my $server = Perl::LanguageServer->new();
apply_all_roles($server, 'Perl::LanguageServer::Methods::textDocument');

my $workspace = Perl::LanguageServer::Workspace->new({ config => { rootUri => 'file:///tmp' } });

my $uri = 'file:///tmp/current.pl';
$workspace->files->{$uri}{text} = <<'PERL';
our $alpha = 1;
sub alpha_helper {
    my $inner = 1;
}
$a
PERL

my $workspace_uri = 'file:///tmp/workspace.pl';
$workspace->symbols->{$workspace_uri} = $workspace->parse_perl_source(
    $workspace_uri,
    <<'PERL'
sub workspace_helper {
}
our $workspace_scalar = 1;
PERL
);

my $scalar_items = $server->_rpcreq_completion(
    $workspace,
    Perl::LanguageServer::Req->new({
        id => '1',
        type => 'request',
        params => {
            textDocument => { uri => $uri },
            position => { line => 4, character => 2 },
        },
    }),
);

ok((grep { $_->{label} eq '$alpha' } @$scalar_items), 'completes current-file scalar variables');
ok(!(grep { $_->{label} eq 'alpha_helper' } @$scalar_items), 'scalar completions do not include bareword symbols');

$workspace->files->{$uri}{text} = <<'PERL';
workspace
PERL
delete $workspace->files->{$uri}{vars};

my $function_items = $server->_rpcreq_completion(
    $workspace,
    Perl::LanguageServer::Req->new({
        id => '2',
        type => 'request',
        params => {
            textDocument => { uri => $uri },
            position => { line => 0, character => 9 },
        },
    }),
);

ok((grep { $_->{label} eq 'workspace_helper' } @$function_items), 'includes workspace functions for bareword completion');
ok(!(grep { $_->{label} eq '$workspace_scalar' } @$function_items), 'bareword completions do not include sigiled variables');

done_testing();
