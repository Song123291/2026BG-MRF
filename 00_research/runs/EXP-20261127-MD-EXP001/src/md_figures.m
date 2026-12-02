function OUT = md_figures(C, G)
%MD_FIGURES  The round's five figures.
%
% THE FIGURES:
%   FIG1  the average prior marginal against the coupling, for the five
%         model arms -- THE M1 FIGURE (the same physics read in two
%         conventions gives opposite directions);
%   FIG2  the tau-direction adjacent joint probability and covariance
%         against the coupling;
%   FIG3  the gap between the production BP prior marginal and the exact
%         prior marginal -- the "side product" the P0 audit calls the most
%         valuable deliverable;
%   FIG4  the D arm's solved field against the node degree, and the
%         Newton convergence;
%   FIG5  the analytic constrained gradient against the finite difference,
%         and the error against the step size.
%
% THE FIGURES ARE LINE PLOTS (no imagesc), so the imagesc orientation
% contract does not apply.  The labels are ASCII (no Chinese font), the
% legends are built from EXPLICIT HANDLES in the order of the plotted
% lines (the automatic legend mode binds the entries in the REVERSE order
% of the axes children and only warns when the counts disagree), and the
% export uses exportgraphics, whose output is CROPPED to the content (so
% the PNG pixel size must not be used to infer the figure layout).

P = md_paths();
R = md_read_csv(fullfile(P.results, 'e1_summary.csv'));
BP = md_read_csv(fullfile(P.results, 'e1_bp.csv'));
DF = md_read_csv(fullfile(P.results, 'e1_dfield.csv'));
E3G = md_read_csv(fullfile(P.results, 'e3_grad.csv'));
E3F = md_read_csv(fullfile(P.results, 'e3_fd.csv'));

files = {};

% =====================================================================
% FIG1 -- the average prior marginal against the coupling
% =====================================================================
fig = figure('Position', [100 100 1100 700], 'Visible', 'off');
ax = axes('Parent', fig);
hold(ax, 'on');
arms = {'A1_0_1_field_fixed', 'A2_ising_field_fixed', 'C_centred', ...
    'D_exact_marginal_match', 'E_independent_BG'};
labs = {'A1: the 0/1 field fixed', 'A2: the Ising field fixed (production)', ...
    'C: centred', 'D: the per-node marginal fixed', 'E: independent BG'};
cols = {[0.80 0.20 0.20], [0.10 0.30 0.70], [0.10 0.55 0.25], ...
    [0.55 0.10 0.55], [0.35 0.35 0.35]};
hs = [];
for i = 1:numel(arms)
    idx = find(strcmp(R.arm, arms{i}));
    [~, o] = sort([R.kappa_prod(idx)]);
    idx = idx(o);
    v = zeros(numel(idx), 1);
    for j = 1:numel(idx), v(j) = R.mean_marginal(idx(j)); end
    h = plot(ax, [R.kappa_prod(idx)], v, '-o', 'LineWidth', 1.8, 'MarkerSize', 5, ...
        'Color', cols{i});
    hs(end + 1) = h; %#ok<AGROW>
end
grid(ax, 'on');
xlabel(ax, 'the production-scale coupling  kappa   (the 0/1 scale is  beta01 = 4 kappa)');
ylabel(ax, 'the average prior marginal  E[t_i]');
title(ax, 'FIG1  the average prior marginal against the coupling: A1 and A2 are the SAME physics in two conventions');
legend(ax, hs, labs, 'Location', 'best');
set(ax, 'FontSize', 10);
files{end + 1} = export(fig, P, 'FIG1_mean_marginal_vs_kappa');

% =====================================================================
% FIG2 -- the tau-direction adjacency statistics
% =====================================================================
fig = figure('Position', [100 100 1100 700], 'Visible', 'off');
ax = axes('Parent', fig);
hold(ax, 'on');
hs = [];
for i = 1:numel(arms)
    idx = find(strcmp(R.arm, arms{i}));
    [~, o] = sort([R.kappa_prod(idx)]);
    idx = idx(o);
    v = zeros(numel(idx), 1);
    for j = 1:numel(idx), v(j) = R.p11_tau_mean(idx(j)); end
    h = plot(ax, [R.kappa_prod(idx)], v, '-o', 'LineWidth', 1.8, 'MarkerSize', 5, ...
        'Color', cols{i});
    hs(end + 1) = h; %#ok<AGROW>
end
grid(ax, 'on');
xlabel(ax, 'the production-scale coupling  kappa');
ylabel(ax, 'the tau-direction adjacent joint probability  E[t_i t_j]');
title(ax, 'FIG2  the tau-direction adjacent joint probability (the D arm rises monotonically)');
legend(ax, hs, labs, 'Location', 'best');
set(ax, 'FontSize', 10);
files{end + 1} = export(fig, P, 'FIG2_tau_joint_vs_kappa');

% =====================================================================
% FIG3 -- the BP-versus-exact prior marginal gap
% =====================================================================
fig = figure('Position', [100 100 1100 700], 'Visible', 'off');
ax = axes('Parent', fig);
hold(ax, 'on');
ks = unique([BP.kappa_prod]);
hs = [];
for dg = [2 3 4]
    v = zeros(numel(ks), 1);
    for i = 1:numel(ks)
        idx = find([BP.kappa_prod] == ks(i) & [BP.degree] == dg);
        m = 0;
        for j = 1:numel(idx), m = max(m, abs(BP.diff_bp_prod(idx(j)))); end
        v(i) = m;
    end
    h = plot(ax, ks, v, '-o', 'LineWidth', 1.8, 'MarkerSize', 5);
    hs(end + 1) = h; %#ok<AGROW>
end
grid(ax, 'on');
xlabel(ax, 'the production-scale coupling  kappa');
ylabel(ax, 'max over the nodes of | BP marginal - exact marginal |');
title(ax, 'FIG3  the production BP prior marginal departs from the exact one more and more');
legend(ax, hs, {'the degree-2 nodes', 'the degree-3 nodes', 'the degree-4 nodes'}, ...
    'Location', 'northwest');
set(ax, 'FontSize', 10);
files{end + 1} = export(fig, P, 'FIG3_bp_minus_exact');

% =====================================================================
% FIG4 -- the D arm's field against the degree, and the Newton convergence
% =====================================================================
fig = figure('Position', [100 100 1200 520], 'Visible', 'off');
ax1 = axes('Parent', fig, 'Position', [0.07 0.16 0.38 0.70]);
ax2 = axes('Parent', fig, 'Position', [0.56 0.16 0.38 0.70]);
hold(ax1, 'on');
ks = unique([DF.kappa_prod]);
hs = [];
for i = 1:numel(ks)
    idx = find([DF.kappa_prod] == ks(i));
    dg = [DF.degree(idx)];
    hv = [DF.h_star(idx)];
    means = zeros(3, 1);
    for d = 1:3
        sel = dg == (d + 1);
        if any(sel), means(d) = mean(hv(sel)); end
    end
    h = plot(ax1, [2 3 4], means, '-o', 'LineWidth', 1.5, 'MarkerSize', 5);
    hs(end + 1) = h; %#ok<AGROW>
end
grid(ax1, 'on');
xlabel(ax1, 'the node degree');
ylabel(ax1, 'the solved 0/1 field  h*');
title(ax1, 'the D arm: h* against the degree');
lg = cell(1, numel(ks));
for i = 1:numel(ks), lg{i} = sprintf('kappa = %.2f', ks(i)); end
legend(ax1, hs, lg, 'Location', 'best');
set(ax1, 'FontSize', 9);

hold(ax2, 'on');
hs2 = [];
for i = 1:numel(ks)
    idx = find([DF.kappa_prod] == ks(i));
    it = [DF.d_iters(idx)];
    er = [DF.d_maxerr(idx)];
    h = plot(ax2, 1:numel(it), er, '-o', 'LineWidth', 1.5, 'MarkerSize', 5);
    hs2(end + 1) = h; %#ok<AGROW>
end
set(ax2, 'YScale', 'log');
grid(ax2, 'on');
xlabel(ax2, 'the Newton iteration');
ylabel(ax2, 'max_i | E_p[t_i] - pi_0 |');
title(ax2, 'the Newton convergence of the D arm');
legend(ax2, hs2, lg, 'Location', 'best');
set(ax2, 'FontSize', 9);
files{end + 1} = export(fig, P, 'FIG4_d_field_and_newton');

% =====================================================================
% FIG5 -- the analytic gradient against the finite difference
% =====================================================================
fig = figure('Position', [100 100 1200 520], 'Visible', 'off');
ax1 = axes('Parent', fig, 'Position', [0.07 0.16 0.38 0.70]);
ax2 = axes('Parent', fig, 'Position', [0.56 0.16 0.38 0.70]);
k0 = 0.30;
sel = find([E3F.kappa_prod] == k0 & [E3F.direction] == 1);
qn = unique(E3F.q_name(sel));
% LEFT PANEL: the best relative error reached by each control distribution
% (the minimum over the five step sizes), one point per q.
hold(ax1, 'on');
hs = [];
best = zeros(numel(qn), 1);
for i = 1:numel(qn)
    idx = find([E3F.kappa_prod] == k0 & [E3F.direction] == 1 & ...
        strcmp(E3F.q_name, qn{i}));
    e = [E3F.rel_err(idx)];
    best(i) = min(e);
    h = plot(ax1, i, best(i), 'o', 'LineWidth', 1.5, 'MarkerSize', 7);
    hs(end + 1) = h; %#ok<AGROW>
end
set(ax1, 'YScale', 'log');
grid(ax1, 'on');
xlim(ax1, [0.4, numel(qn) + 0.6]);
xlabel(ax1, 'the control distribution q');
ylabel(ax1, 'the best relative error over the step sizes');
title(ax1, 'the analytic gradient against the finite difference (kappa = 0.30)');
set(ax1, 'XTick', 1:numel(qn), 'XTickLabel', qn, 'TickLabelInterpreter', 'none');
lg = legend(ax1, hs, qn, 'Location', 'best');
set(lg, 'Interpreter', 'none');
set(ax1, 'FontSize', 9);

hold(ax2, 'on');
hs2 = [];
for i = 1:numel(qn)
    idx = find([E3F.kappa_prod] == k0 & [E3F.direction] == 1 & ...
        strcmp(E3F.q_name, qn{i}));
    [~, o] = sort([E3F.eps(idx)]);
    idx = idx(o);
    h = plot(ax2, [E3F.eps(idx)], [E3F.rel_err(idx)], '-o', 'LineWidth', 1.5, ...
        'MarkerSize', 5);
    hs2(end + 1) = h; %#ok<AGROW>
end
set(ax2, 'YScale', 'log');
grid(ax2, 'on');
xlabel(ax2, 'the finite-difference step size  eps');
ylabel(ax2, 'the relative error');
title(ax2, 'the step-size stability (kappa = 0.30)');
lg6 = legend(ax2, hs2, qn, 'Location', 'best');
set(lg6, 'Interpreter', 'none');
set(ax2, 'FontSize', 9);
files{end + 1} = export(fig, P, 'FIG5_gradient_certificate');

OUT = struct('files', {files});
fprintf('md_figures: %d figures written\n', numel(files));
end

% -------------------------------------------------------------------------
function out = export(fig, P, name)
png = fullfile(P.figures, [name '.png']);
pdf = fullfile(P.figures, [name '.pdf']);
exportgraphics(fig, png, 'Resolution', 200);
exportgraphics(fig, pdf, 'ContentType', 'vector');
close(fig);
out = [name '.png'];
end
