% figs_fixednames_r1.m — 五臂固定命名增益图（GAMP 改版 R3；版式沿用 FIXEDNAMES R1）。
% 历史缺陷（FIXEDNAMES 轮登记）：增益图把强制句并入 tiledlayout 标题第 2 行，
% 1000px 图宽下句尾被右缘裁切（PNG 与 PDF 均如此，实渲染实证）。R1 已把强制句
% 移入图级底部注释框；本版沿用该版式，**强制句内容已按 2026-10-09 GAMP 改版
% 重写**（旧句"五条曲线均为统一 UAMP 似然…"已失效，不得复用）。
% 本版身份：臂 1 = GMD-GAMP-SBL（GMD 分解 + 双模块 GAMP）；臂 2-5 = UAMP 臂。
% 输出文件名带 r3_gamp 后缀，**刻意不与旧 GMD-UAMP 曲线同名**，防止旧图被误
% 当作新结果；旧图（fig_v599u5_fixednames_*）原样保留、本脚本不触碰。
% 数据唯一来源：results/CURRENT_PROGRAM_R2/<runID>/stats_v2r1/{stats_v2r1_per_snr.csv,stats_v2r1_overall.csv}（本轮 run 输出）。
% 新文件名：fig_v599u5_r3_gamp_gain_vs_bgmrf.{png,pdf,fig}
% 核验：对象级断言（XData/YData/CI 增量/颜色/名称/图例/刻度/注释句逐字）
%       → object_checks_r3_gamp.csv；数值容差 1e-10；名称与强制句逐字精确。
sd = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(sd));   % measured: current_program/common x2 = project root
% runID (path adaptation): workspace run_id > env CURRENT_PROGRAM_RUNID; required.
if ~exist('run_id', 'var') || isempty(run_id)
    run_id = getenv('CURRENT_PROGRAM_RUNID');
end
assert(~isempty(run_id), 'U5F1:RUN_ID', ...
    'run_id required: set workspace variable run_id or env CURRENT_PROGRAM_RUNID');
src = fullfile(root, 'results', 'CURRENT_PROGRAM_R2', run_id, 'stats_v2r1');
out = fullfile(root, 'results', 'CURRENT_PROGRAM_R2', run_id, 'figs_fixednames_r1');
assert(exist(out, 'dir') ~= 7 && exist(out, 'file') == 0, ...
    'U5F1:REFUSE_OVERWRITE', 'figure output directory already exists: %s', out);
mkdir(out);
diary(fullfile(out, 'figs_log_fixednames_r1.txt'));
try
    T = readtable(fullfile(src, 'stats_v2r1_per_snr.csv'));
    To = readtable(fullfile(src, 'stats_v2r1_overall.csv'));
    names = arm_identity_v2r1('display_names');
    arms = arm_identity_v2r1('current_keys');
    engines = arm_identity_v2r1('engines');
    assert(strcmp(engines{1},'GAMP') && all(strcmp(engines(2:5),'UAMP')), ...
        'U5G3:ENGINES','arm 1 must be the only GAMP-engine arm');
    cols = [0.8500 0.3250 0.0980; 0.0000 0.4470 0.7410; 0.9290 0.6940 0.1250; ...
            0.4940 0.1840 0.5560; 0.4660 0.6740 0.1880];
    mks = {'o', 's', '+', '^', 'd'};
    snrs = 0:5:30;
    der = [1 3 4 5]; bg = 2;
    % Identity statement REWRITTEN for the GAMP revision (2026-10-09): the old
    % "all five share one UAMP likelihood" sentence is no longer true and must
    % not be reused. Arm 1 now runs GMD decomposition + two-module GAMP.
    NOTE = ['GMD 曲线使用 GMD 分解 + 双模块 GAMP（gmd_two_module_v5361），' ...
            '不使用统一 UAMP 似然；其余四条曲线使用统一 UAMP 似然。' ...
            '其中 PC-SBL / HB-VBI / E-SBL 为所列算法先验在 UAMP 下的派生实现，' ...
            '不是原算法完整实现；BG+MRF 为忠实实现。' ...
            '本图不使用任何旧的 GMD-UAMP 曲线。'];
    YFONT = 'Microsoft YaHei';
    chk = {}; nchk = 0;

    for a = 1:5
        ia = find(strcmp(T.arm, arms{a}));
        assert(isequal(T.snrp_dB(ia)', snrs), 'U5R1:DATA', 'curve order %s', arms{a});
    end

    fig = figure('Visible', 'off', 'Position', [60 60 1000 720]);
    tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
    % Bottom margin must clear BOTH the 3-line engine statement AND the OVERALL
    % panels' x tick labels. The GAMP statement is longer than the old UAMP one,
    % so the reserved band grew; the previous 0.075 let the annotation box overlap
    % the OVERALL x tick labels (found by actual PNG inspection, 2026-10-09).
    tl.InnerPosition = [0.02 0.155 0.96 0.765];
    title(tl, 'V599-UAMP5 gain = comparison arm - BG+MRF (dB; positive = worse)', ...
        'FontSize', 11);
    eb = gobjects(4, 4);
    for cal = 1:2
        if cal == 1, gcol = {'gain_a', 'gain_a_lo', 'gain_a_hi'}; yl = 'gain (dB), caliber a';
        else, gcol = {'gain_b', 'gain_b_lo', 'gain_b_hi'}; yl = 'gain (dB), caliber b';
        end
        ax = nexttile(cal); hold on;
        for j = 1:4
            a = der(j); ia = find(strcmp(T.arm, arms{a}));
            g = T.(gcol{1})(ia); lo = T.(gcol{2})(ia); hi = T.(gcol{3})(ia);
            eb(j, cal) = errorbar(snrs, g, g - lo, hi - g, ['-' mks{a}], ...
                'Color', cols(a, :), 'LineWidth', 1.4, 'MarkerSize', 5, ...
                'DisplayName', names{a});
        end
        yline(0, 'k:', '0 dB', 'HandleVisibility', 'off');
        grid on; xlabel('SNRp (dB)'); ylabel(yl);
        legend(eb(:, cal), 'Location', 'best');
        title(['per-SNR, caliber ', char(96 + cal)]);
        ax2 = nexttile(cal + 2); hold on;
        go = To.(gcol{1})(der); glo = To.(gcol{2})(der); ghi = To.(gcol{3})(der);
        for j = 1:4
            a = der(j);
            eb(j, cal + 2) = errorbar(j, go(j), go(j) - glo(j), ghi(j) - go(j), mks{a}, ...
                'Color', cols(a, :), 'LineWidth', 1.4, 'MarkerSize', 7, ...
                'MarkerFaceColor', cols(a, :), 'DisplayName', names{a});
        end
        set(ax2, 'XTick', 1:4, 'XTickLabel', {names{1}, names{3}, names{4}, names{5}}, ...
            'XTickLabelRotation', 0, 'FontSize', 8);
        yline(0, 'k:', '0 dB', 'HandleVisibility', 'off');
        grid on; xlim([0.5 4.5]); ylabel(['OVERALL ' yl]);
        title(['OVERALL, caliber ', char(96 + cal), ' (separate panel)']);
    end
    annotation(fig, 'textbox', [0.02 0.005 0.96 0.135], 'String', NOTE, ...
        'FontName', YFONT, 'FontSize', 9, 'EdgeColor', [0.6 0.6 0.6], ...
        'Interpreter', 'none', ...
        'VerticalAlignment', 'middle', 'FitBoxToText', 'off');

    % ---- 对象级核验（读回句柄；数值 1e-10；名称逐字） ----
    for p = 1:4
        if mod(p - 1, 2) == 0, gname = 'gain_a'; else, gname = 'gain_b'; end
        for j = 1:4
            a = der(j);
            if p <= 2
                ia = find(strcmp(T.arm, arms{a}));
                g = T.(gname)(ia); lo = T.([gname '_lo'])(ia); hi = T.([gname '_hi'])(ia);
                xd = snrs(:);
            else
                g = To.(gname)(a); lo = To.([gname '_lo'])(a); hi = To.([gname '_hi'])(a);
                xd = j;
            end
            e = eb(j, p);
            nchk = nchk + 1;
            ok = max(abs(e.XData(:) - xd(:))) <= 1e-10 && ...
                 max(abs(e.YData(:) - g(:))) <= 1e-10 && ...
                 max(abs(e.YNegativeDelta(:) - (g(:) - lo(:)))) <= 1e-10 && ...
                 max(abs(e.YPositiveDelta(:) - (hi(:) - g(:)))) <= 1e-10 && ...
                 max(abs(e.Color - cols(a, :))) <= 1e-10 && ...
                 strcmp(e.DisplayName, names{a});
            if ok, v = 'PASS'; else, v = 'FAIL'; end
            chk(end+1, :) = {sprintf('R3_gain_p%d_arm%d', p, a), v}; %#ok<AGROW>
        end
    end
    allax = findobj(fig, 'Type', 'axes');
    for cal = 1:2
        if cal == 1, pat = 'OVERALL, caliber a'; else, pat = 'OVERALL, caliber b'; end
        ttl = arrayfun(@(x) string(x.Title.String), allax, 'UniformOutput', false);
        axo = allax(cellfun(@(s) contains(s, pat), ttl));
        nchk = nchk + 1;
        okx = numel(axo) == 1 && ...
              isequal(cellstr(axo.XTickLabel(:)), cellstr({names{1}; names{3}; names{4}; names{5}})) ...
              && isequal(axo.XTick(:), (1:4).');
        if okx, v = 'PASS'; else, v = 'FAIL'; end
        chk(end+1, :) = {sprintf('R3_overall%d_xticks', cal), v}; %#ok<AGROW>
        nchk = nchk + 1;
        glo_ci = To.([char(97 + cal - 1) '_ci_lo']);
        ghi_ci = To.([char(97 + cal - 1) '_ci_hi']);
        okg = all(isfinite(glo_ci(der))) && all(glo_ci(der) <= ghi_ci(der));
        if okg, v = 'PASS'; else, v = 'FAIL'; end
        chk(end+1, :) = {sprintf('R3_overall%d_ci_finite', cal), v}; %#ok<AGROW>
    end
    tb = findall(fig, '-isa', 'matlab.graphics.shape.TextBox');
    nchk = nchk + 1;
    okn = false;
    for q = 1:numel(tb)
        if isequal(tb(q).String, NOTE), okn = true; end
    end
    if okn, v = 'PASS'; else, v = 'FAIL'; end
    chk(end+1, :) = {'R3_note_verbatim', v}; %#ok<AGROW>
    nchk = nchk + 1;
    okt = numel(tl) == 1 && numel(string(tl.Title.String)) == 1 && ...
          contains(string(tl.Title.String), 'gain = comparison arm - BG+MRF');
    if okt, v = 'PASS'; else, v = 'FAIL'; end
    chk(end+1, :) = {'R3_title_singleline', v}; %#ok<AGROW>

    tag = 'fig_v599u5_r3_gamp_gain_vs_bgmrf';
    exportgraphics(fig, fullfile(out, [tag '.png']), 'Resolution', 220);
    exportgraphics(fig, fullfile(out, [tag '.pdf']), 'ContentType', 'vector');
    savefig(fig, fullfile(out, [tag '.fig']));
    close(fig);

    fid = fopen(fullfile(out, 'object_checks_r3_gamp.csv'), 'w');
    fprintf(fid, 'check,verdict\n');
    for i = 1:size(chk, 1), fprintf(fid, '%s,%s\n', chk{i, 1}, chk{i, 2}); end
    fclose(fid);
    nfail = sum(strcmp(chk(:, 2), 'FAIL'));
    fprintf('OBJECT_CHECKS_R3 total=%d fail=%d\n', size(chk, 1), nfail);
    if nfail == 0 && nchk == size(chk, 1)
        fprintf('=== V599_R3_GAMP_OBJECTCHECKS_PASS ===\n');
    else
        fprintf('R3_GAMP_FIGS_FAIL\n');
    end
catch err
    fprintf('R3_GAMP_ABORT: %s\n', err.message);
    diary('off');
    rethrow(err);
end
diary('off');
