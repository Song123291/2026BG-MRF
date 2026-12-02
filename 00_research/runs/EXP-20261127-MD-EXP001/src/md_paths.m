function P = md_paths()
%MD_PATHS  The directories of EXP-20261127-MD-EXP001.
%
% The round root is derived from this file's own location (src/ is directly
% under the round root), so the round can be moved without editing code.

here = fileparts(mfilename('fullpath'));
P = struct();
P.root = fileparts(here);
P.src = fullfile(P.root, 'src');
P.tests = fullfile(P.root, 'tests');
P.tools = fullfile(P.root, 'tools');
P.protocol = fullfile(P.root, 'protocol');
P.data = fullfile(P.root, 'data');
P.results = fullfile(P.root, 'results');
P.figures = fullfile(P.root, 'figures');
P.logs = fullfile(P.root, 'logs');
P.report = fullfile(P.root, 'report');
P.evidence = fullfile(P.root, 'evidence');
P.checks_file = fullfile(P.root, 'checks.txt');
P.config_file = fullfile(P.root, 'config_snapshot.yaml');
P.round_id = 'EXP-20261127-MD-EXP001';
end
