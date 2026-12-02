function OUT = md_finalize(C, G, S)
%MD_FINALIZE  The post-run sequence, in the ORDER the disciplines require.
%
%   1. THE UNIT TESTS.  They must pass BEFORE the identity is frozen: a
%      defect found here would change src/ or tests/, which invalidates the
%      identity and therefore the delivered results.
%   2. THE IDENTITY (src/*.m + tests/*.m, per-file SHA-256).  It is written
%      to protocol/FROZEN_SHA256.csv and protocol/GROUP_IDENTITIES.csv.
%   3. THE ACCEPTANCE VERDICT (md_checks), which RE-READS the delivered
%      files from the disk and recomputes every statistic with an
%      independent implementation.
%   4. THE FIGURES.
%
% A failure at any step is REPORTED, never swallowed.

P = md_paths();
addpath(P.src);
addpath(P.tests);
addpath(P.tools);
OUT = struct();
OUT.tests = struct();

fprintf('== 1. the unit tests ==\n');
fprintf('-- t_conv_factor --\n');
t1 = t_conv_factor(C, G, S);
fprintf('-- t_enum_vs_stripe --\n');
t2 = t_enum_vs_stripe(C, G, S);
fprintf('-- t_edge_direction --\n');
t3 = t_edge_direction(C, G);
fprintf('-- t_mle_small --\n');
t4 = t_mle_small(C, G, S);
fprintf('-- t_negctl --\n');
t5 = t_negctl(C, G, S);
OUT.tests = struct('t_conv_factor', t1, 't_enum_vs_stripe', t2, ...
    't_edge_direction', t3, 't_mle_small', t4, 't_negctl', t5);
fprintf('  the unit tests: %d of 5 passed\n', sum([t1 t2 t3 t4 t5]));

fprintf('\n== 2. the identity ==\n');
id = md_identity(true);
fprintf('  the identity: %s\n', id.identity);
fprintf('  the files: %d\n', id.n_files);
for g = 1:numel(id.group_names)
    gn = id.group_names{g};
    fprintf('    %-6s %s  (%d files)\n', gn, id.group_ids.(gn), ...
        sum(strcmp(id.groups, gn)));
end
OUT.identity = id.identity;

fprintf('\n== 3. the acceptance verdict ==\n');
ck = md_checks();
OUT.checks = ck;

fprintf('\n== 4. the figures ==\n');
fig = md_figures(C, G);
OUT.figures = fig.files;
end
