function P = md_paths()
%MD_PATHS  The directories of EXP-20261128-MD-EXP001-REPAIR.
%
% The round root is derived from this file's own location (src/ is directly
% under the round root), so the round can be moved without editing code.
%
% REPAIR ROUND (2026-11-28): the round id, the round's own script, and the
% THREE separate verdict files are the repair round's additions to the
% legacy md_paths.m (which is otherwise byte-identical; see
% protocol/VENDOR_SOURCES.csv).
%
% THE THREE VERDICT FILES (R1 of the repair plan):
%   checks_original.txt   the LITERAL verdicts under the ORIGINAL P0 criteria
%                         (a failure here CANNOT be offset by auxiliary
%                         evidence)
%   checks_diagnostic.txt  explanatory checks (step-size trends, normalised
%                         residuals) -- they DO NOT substitute for the original
%   checks.txt             the summary; all_pass is false whenever a required
%                         correctness or resource gate fails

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
P.stats = fullfile(P.root, 'stats');
P.raw = fullfile(P.root, 'raw');
P.env = fullfile(P.root, 'env');
P.checks_file = fullfile(P.root, 'checks.txt');
P.checks_original_file = fullfile(P.root, 'checks_original.txt');
P.checks_diagnostic_file = fullfile(P.root, 'checks_diagnostic.txt');
P.config_file = fullfile(P.root, 'config_snapshot.yaml');
P.round_id = 'EXP-20261128-MD-EXP001-REPAIR';
P.legacy_round_id = 'EXP-20261127-MD-EXP001';
end
