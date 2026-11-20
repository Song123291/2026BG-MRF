% FIGS_FULL_COMPARE_R3 — 五臂全对比正式图（R3 full-compare run level）。
%
% 本脚本只画图、只导出曲线 CSV、只做对象级核验；不跑任何实验、不重算统计、
% 不改写输入表。数据唯一来源是本次正式配对运行的统计表：
%   <ROOT>/results/CURRENT_PROGRAM_R2/<runID>/stats_full_r3/
%       fc_per_snr.csv  fc_overall.csv  fc_timing.csv
% 以及同一次运行的生产原始表 <ROOT>/results/CURRENT_PROGRAM_R2/<runID>/persample_v2.csv
% （后者只用于"这是正式全对比运行"守卫，见 U5F3:NOT_A_FULL_RUN）。
%
% 五臂身份（键 / 图例名 / 引擎 / 预算文本）全部来自 config/arm_identity_v2r1.m，
% **本文件不硬编码五臂清单**；配色/标记只按臂序号索引（见 local_arm_style）。
%
% 输出（<ROOT>/results/CURRENT_PROGRAM_R2/<runID>/figs_full_r3/）：
%   fig_full_r3_nmse_a.{png,pdf,fig}  caliber a：逐信道 dB 再平均
%   fig_full_r3_nmse_b.{png,pdf,fig}  caliber b：线性平均再取 dB
%   fig_full_r3_time.{png,pdf,fig}    算法调用端到端耗时 mean cost_s（对数纵轴）
%   curve_nmse_a_r3.csv / curve_nmse_b_r3.csv / curve_time_r3.csv
%   object_checks_full_r3.csv
%   figs_log_full_r3.txt（diary）
% 文件名刻意与既有增益图族 fig_v599u5_r3_gamp_gain_vs_bgmrf.* 及各版 nmse 主图
% 区分（U5F3:TAG_COLLISION 断言），避免旧图被误当成本轮结果。
%
% 图上的"耗时"口径（已写入曲线 CSV 的 note 列）：
%   算法调用端到端耗时 = 输入校验 + 准备 + 求解（臂 1 含 GMD 分解），
%   **不含**数据生成、统计与绘图。外层次数相同不等于计算量相同。
%   臂 1（GMD-GAMP-SBL）单独埋点了 GMD 分解（cost_prep_s）；
%   臂 2-5 是单循环求解器，没有可单独切分的分解步骤，cost_prep_s 为 NaN
%   （"未单独埋点"，不等于分解耗时为零）。
%
% 耗时图**不画误差条**：本轮协议没有为耗时登记任何区间估计，编造一条
% （例如拿 median/p95 当 CI）会把未登记的量伪装成已登记的不确定性。
% 分散度的 median/p95 如实写进 curve_time_r3.csv 供机器读取；对象级核验
% 相应地断言耗时序列**没有**误差条（fig_*_time_arm*_no_errorbars）。
%
% 数值容差（先登记，不为通过而放宽）：对象级数值断言一律 1e-10；
% CI 端点次序 1e-12；逐 SNR 表与 OVERALL 表的 a 口径交叉一致性 1e-9 dB
% （与 stats_v2r1 的 CSV 文本精度一致）；CSV 回读一致性 1e-10。
%
% 路径安全（沿用 figs_fixednames_r1 / stats_v2r1 的约定）：
%   run_id  取工作区变量，否则环境变量 CURRENT_PROGRAM_RUNID，缺失即报错；
%   输入目录先 java.io.File 取规范路径再做前缀门（默认只允许
%   <ROOT>/results/CURRENT_PROGRAM_R2/；显式 stats_dir/input_dir 覆盖时
%   只允许 <ROOT>/results/，覆盖门仅供合成自测使用并会在日志中标注）；
%   输出目录必须不存在（拒绝覆盖）；diary 包 try/catch 且失败原样 rethrow。
%
% MATLAB R2023b。本文件不含 clear；所有 assert 均为三参数形式；
% 局部函数只在文件末尾；不使用 prctile（本脚本只读已算好的区间）。

sd    = fileparts(mfilename('fullpath'));
root  = fileparts(fileparts(sd));    % 逐级上溯两层 = 项目根（与 figs_fixednames_r1 同）
pkg   = fileparts(sd);               % <ROOT>/current_program_r2

% ---- run identity ---------------------------------------------------------
if ~exist('run_id', 'var') || isempty(run_id)
    run_id = getenv('CURRENT_PROGRAM_RUNID');
end
assert((ischar(run_id) || isstring(run_id)) && ~isempty(strtrim(char(string(run_id)))), ...
    'U5F3:RUN_ID', ['run_id required: set the workspace variable run_id or the ' ...
    'environment variable CURRENT_PROGRAM_RUNID']);
run_id = char(string(run_id));
assert(isempty(regexp(run_id, '[\\/:*?"<>|]', 'once')), 'U5F3:RUN_ID_CHARS', ...
    'run_id must be a plain directory name; got: %s', run_id);

% ---- input / output location ---------------------------------------------
using_override = false;
if exist('stats_dir', 'var') && ~isempty(stats_dir)
    src = char(string(stats_dir));
    using_override = true;
elseif exist('input_dir', 'var') && ~isempty(input_dir)
    src = char(string(input_dir));
    using_override = true;
else
    src = fullfile(root, 'results', 'CURRENT_PROGRAM_R2', run_id, 'stats_full_r3');
end
assert(exist(src, 'dir') == 7, 'U5F3:STATS_DIR', ...
    'stats_full_r3 directory not found: %s', src);
src_c   = local_canon(src);
run_dir = fileparts(src_c);
if using_override
    allowed = [local_canon(fullfile(root, 'results')) filesep];
else
    allowed = [local_canon(fullfile(root, 'results', 'CURRENT_PROGRAM_R2')) filesep];
end
assert(strncmpi(src_c, allowed, numel(allowed)), 'U5F3:PATH_GUARD', ...
    'stats input is outside the allowed tree: %s (allowed: %s)', src_c, allowed);
out = fullfile(run_dir, 'figs_full_r3');
assert(exist(out, 'dir') ~= 7 && exist(out, 'file') == 0, 'U5F3:REFUSE_OVERWRITE', ...
    'figure output directory already exists (refusing to overwrite): %s', out);
mkdir(out);
diary(fullfile(out, 'figs_log_full_r3.txt'));

try
    fprintf('U5F3 run_id     = %s\n', run_id);
    fprintf('U5F3 stats dir  = %s\n', src_c);
    fprintf('U5F3 run dir    = %s\n', run_dir);
    fprintf('U5F3 figure dir = %s\n', out);
    fprintf('U5F3 override   = %d (1 = explicit stats_dir/input_dir)\n', using_override);
    chk = cell(0, 2);

    % ---- arm identity: single source of truth -----------------------------
    assert(exist('arm_identity_v2r1', 'file') == 2, 'U5F3:ARMID_PATH', ...
        ['arm_identity_v2r1 is not on the MATLAB path; run ' ...
         'run(''<ROOT>/current_program_r2/setup_current_program.m'') first']);
    arms    = arm_identity_v2r1('current_keys');
    names   = arm_identity_v2r1('display_names');
    engines = arm_identity_v2r1('engines');
    budtext = arm_identity_v2r1('inner_budget_text');
    nA = numel(arms);
    [~, ~, ~, nstyle] = local_arm_style(1);
    assert(nA == nstyle && numel(names) == nA && numel(engines) == nA && ...
        numel(budtext) == nA, 'U5F3:ARMID_COUNT', ...
        'arm registry size %d does not match display/budget tables', nA);
    igamp = find(strcmp(engines, 'GAMP'));
    assert(numel(igamp) == 1, 'U5F3:ENGINE_COUNT', ...
        'exactly one arm must use the GAMP engine; got %d', numel(igamp));
    fprintf('U5F3 arms: %s\n', strjoin(cellfun(@(a, d) sprintf('%d:%s(%s)', ...
        find(strcmp(arms, a), 1), a, d), arms, names, 'UniformOutput', false), ' '));

    % ---- frozen protocol: SNR grid / channel count / bootstrap registration
    P = load(fullfile(pkg, 'assets', 'protocol_v2.mat'));
    assert(isfield(P, 'status') && strcmp(P.status, 'FROZEN'), 'U5F3:PROTOCOL', ...
        'assets/protocol_v2.mat is not the FROZEN protocol asset');
    snrs = P.model.snrs(:)';
    nC   = numel(P.chan_seeds);
    B    = P.bootstrap.B;
    bsd  = P.bootstrap.seed;
    assert(isequal(snrs, 0:5:30), 'U5F3:SNR_GRID', ...
        'frozen SNR grid is not 0:5:30 (%s)', mat2str(snrs));
    assert(nC == 300, 'U5F3:NCHAN', ...
        'frozen protocol channel count is %d; expected 300', nC);
    assert(B == 5000 && bsd == 982001, 'U5F3:BOOT', ...
        'bootstrap B/seed are not the registered replay values (B=%d, seed=%d)', B, bsd);
    CI_TYPE = sprintf('channel-cluster bootstrap percentile 95%% (B=%d, seed %d)', B, bsd);

    % ---- read the three stats tables --------------------------------------
    Tp = local_read_csv(fullfile(src, 'fc_per_snr.csv'));
    To = local_read_csv(fullfile(src, 'fc_overall.csv'));
    Tt = local_read_csv(fullfile(src, 'fc_timing.csv'));
    local_require_cols(Tp, {'arm', 'snrp_dB', 'n', 'a_dB', 'a_lo', 'a_hi', ...
        'b_dB', 'b_lo', 'b_hi'}, 'fc_per_snr.csv');
    local_require_cols(To, {'arm', 'display_name', 'engine', 'a_overall', 'a_lo', ...
        'a_hi', 'b_overall', 'b_lo', 'b_hi'}, 'fc_overall.csv');
    local_require_cols(Tt, {'arm', 'display_name', 'engine', 'snrp_dB', 'mean_cost_s', ...
        'median_cost_s', 'p95_cost_s', 'mean_cost_prep_s', 'prep_split_available'}, ...
        'fc_timing.csv');
    chk = local_add(chk, 'input_schemas_present', true, '');

    % ---- FULL-RUN GUARD ---------------------------------------------------
    % 只有生产 main 写出的完整配对运行才画得出这三张图。旧的增益图/合成接线运行
    % 的 persample_v2.csv 没有 obs_id 等生产列，据此拒绝，避免把旧结果或合成数据
    % 当成本轮正式图汇报。
    ps_path = fullfile(run_dir, 'persample_v2.csv');
    assert(exist(ps_path, 'file') == 2, 'U5F3:NO_PERSAMPLE', ...
        'persample_v2.csv not found next to the stats tables: %s', ps_path);
    PS = local_read_csv(ps_path);
    assert(ismember('obs_id', PS.Properties.VariableNames), 'U5F3:NOT_A_FULL_RUN', ...
        ['persample_v2.csv in %s has no obs_id column, so this is not a ' ...
         'production full-compare run (gain-figure / synthetic wiring runs are ' ...
         'rejected here)'], run_dir);
    local_require_cols(PS, {'chan_seed', 'snrp_dB', 'arm', 'engine', 'obs_id', ...
        'NMSE_linear', 'cost_s', 'cost_prep_s', 'cost_iter_s'}, 'persample_v2.csv');
    assert(isnumeric(PS.obs_id), 'U5F3:NOT_A_FULL_RUN', ...
        'persample_v2.csv obs_id must be numeric (noise seed), got %s', class(PS.obs_id));
    assert(height(PS) == nC * numel(snrs) * nA, 'U5F3:NOT_A_FULL_RUN', ...
        'persample_v2.csv has %d rows; a production full run has %d', ...
        height(PS), nC * numel(snrs) * nA);
    assert(all(isfinite(PS.obs_id)) && all(PS.NMSE_linear > 0), 'U5F3:NOT_A_FULL_RUN', ...
        'persample_v2.csv obs_id/NMSE_linear are degenerate');
    chk = local_add(chk, 'fullrun_obs_id_column', true, '');
    chk = local_add(chk, 'fullrun_persample_rows', height(PS) == nC * numel(snrs) * nA, '');
    % 每 (chan_seed, snrp) 单元必须恰好 nA 行且共享同一 obs_id（共享观测契约）。
    key = PS.snrp_dB * 1e7 + PS.chan_seed;
    uk  = unique(key);
    obs_shared = numel(uk) == nC * numel(snrs);
    for q = 1:numel(uk)
        sel = key == uk(q);
        if nnz(sel) ~= nA || numel(unique(PS.obs_id(sel))) ~= 1
            obs_shared = false;
            break;
        end
    end
    assert(obs_shared, 'U5F3:NOT_A_FULL_RUN', ...
        'persample_v2.csv is not a shared-observation full run (5 arms per cell, one obs_id)');
    chk = local_add(chk, 'fullrun_shared_observation', obs_shared, '');

    % ---- fc_per_snr: shape / coverage ------------------------------------
    armcol = cellstr(string(Tp.arm));
    assert(height(Tp) == nA * numel(snrs), 'U5F3:ROWS', ...
        'fc_per_snr.csv has %d rows; expected %d (= 5 arms x 7 SNR)', ...
        height(Tp), nA * numel(snrs));
    assert(all(Tp.n == nC), 'U5F3:NCELL', ...
        'fc_per_snr.csv per-cell channel count is not %d everywhere (min %d, max %d)', ...
        nC, min(Tp.n), max(Tp.n));
    assert(isequal(local_armset(Tp.arm), local_armset(arms)), 'U5F3:ARM_SET', ...
        'fc_per_snr.csv arm keys do not match the arm registry');
    amap = zeros(height(Tp), 1);
    for a = 1:nA
        amap(strcmp(armcol, arms{a})) = a;
    end
    assert(all(amap > 0), 'U5F3:UNKNOWN_ARM', ...
        'fc_per_snr.csv contains a row whose arm key is not in the registry');
    assert(numel(unique(amap * 1e3 + Tp.snrp_dB)) == nA * numel(snrs), 'U5F3:UNIQUE_CELL', ...
        'fc_per_snr.csv contains a duplicated (arm, SNR) cell');
    chk = local_add(chk, 'persnr_rowcount', height(Tp) == nA * numel(snrs), '');
    chk = local_add(chk, 'persnr_300_per_cell', all(Tp.n == nC), '');
    chk = local_add(chk, 'persnr_arm_set', isequal(local_armset(Tp.arm), local_armset(arms)), '');

    % ---- fc_overall / fc_timing: shape / identity ------------------------
    armco = cellstr(string(To.arm));
    armct = cellstr(string(Tt.arm));
    assert(height(To) == nA, 'U5F3:OVERALL_ROWS', ...
        'fc_overall.csv has %d rows; expected %d', height(To), nA);
    assert(height(Tt) == nA * numel(snrs), 'U5F3:TIMING_ROWS', ...
        'fc_timing.csv has %d rows; expected %d', height(Tt), nA * numel(snrs));
    assert(isequal(local_armset(To.arm), local_armset(arms)), 'U5F3:OVERALL_ARMS', ...
        'fc_overall.csv arm keys do not match the arm registry');
    assert(isequal(local_armset(Tt.arm), local_armset(arms)), 'U5F3:TIMING_ARMS', ...
        'fc_timing.csv arm keys do not match the arm registry');
    idok = true;
    for a = 1:nA
        if ~strcmp(To.display_name(find(strcmp(armco, arms{a}))), names{a}) || ...
           ~strcmp(To.engine(find(strcmp(armco, arms{a}))), engines{a})
            idok = false;
        end
    end
    assert(idok, 'U5F3:OVERALL_IDENTITY', ...
        'fc_overall.csv display_name/engine disagree with arm_identity_v2r1');
    chk = local_add(chk, 'overall_identity_names_engines', idok, '');

    % ---- extract the three curve sets (nS x nA) ---------------------------
    nS = numel(snrs);
    VA = nan(nS, nA); LA = nan(nS, nA); HA = nan(nS, nA);
    VB = nan(nS, nA); LB = nan(nS, nA); HB = nan(nS, nA);
    CM = nan(nS, nA); CD = nan(nS, nA); CP = nan(nS, nA);
    CMED = nan(nS, nA); CP95 = nan(nS, nA); CPRP = nan(nS, nA);
    for a = 1:nA
        for s = 1:nS
            ip = find(strcmp(armcol, arms{a}) & Tp.snrp_dB == snrs(s));
            assert(numel(ip) == 1, 'U5F3:CELL_MISSING', ...
                'fc_per_snr.csv cell missing or duplicated: arm=%s snr=%g', arms{a}, snrs(s));
            VA(s, a) = Tp.a_dB(ip); LA(s, a) = Tp.a_lo(ip); HA(s, a) = Tp.a_hi(ip);
            VB(s, a) = Tp.b_dB(ip); LB(s, a) = Tp.b_lo(ip); HB(s, a) = Tp.b_hi(ip);
            it = find(strcmp(armct, arms{a}) & Tt.snrp_dB == snrs(s));
            assert(numel(it) == 1, 'U5F3:TIMING_CELL_MISSING', ...
                'fc_timing.csv cell missing or duplicated: arm=%s snr=%g', arms{a}, snrs(s));
            CM(s, a) = Tt.mean_cost_s(it); CMED(s, a) = Tt.median_cost_s(it);
            CP95(s, a) = Tt.p95_cost_s(it); CPRP(s, a) = Tt.mean_cost_prep_s(it);
        end
    end
    assert(all(isfinite([VA(:); LA(:); HA(:); VB(:); LB(:); HB(:)])), 'U5F3:NONFINITE_NMSE', ...
        'fc_per_snr.csv caliber a/b columns contain non-finite values');
    assert(all(LA(:) <= VA(:) + 1e-12) && all(HA(:) >= VA(:) - 1e-12), 'U5F3:CI_ORDER_A', ...
        'fc_per_snr.csv caliber a CI is not ordered (a_lo > a_dB or a_hi < a_dB)');
    assert(all(LB(:) <= VB(:) + 1e-12) && all(HB(:) >= VB(:) - 1e-12), 'U5F3:CI_ORDER_B', ...
        'fc_per_snr.csv caliber b CI is not ordered (b_lo > b_dB or b_hi < b_dB)');
    assert(min(VB(:) - VA(:)) >= -1e-9, 'U5F3:JENSEN', ...
        'caliber b is below caliber a somewhere (Jensen violation), min(b-a)=%.6g dB', ...
        min(VB(:) - VA(:)));
    assert(all(isfinite(CM(:))) && all(CM(:) > 0), 'U5F3:TIMING_RANGE', ...
        'fc_timing.csv mean_cost_s must be finite and positive for a log-scale axis');
    assert(all(CMED(:) <= CP95(:) + 1e-12), 'U5F3:TIMING_QUANTILES', ...
        'fc_timing.csv median_cost_s exceeds p95_cost_s');
    chk = local_add(chk, 'persnr_ci_ordered', ...
        all(LA(:) <= VA(:) + 1e-12) && all(HA(:) >= VA(:) - 1e-12) && ...
        all(LB(:) <= VB(:) + 1e-12) && all(HB(:) >= VB(:) - 1e-12), '');
    chk = local_add(chk, 'persnr_jensen_b_ge_a', min(VB(:) - VA(:)) >= -1e-9, '');

    % 耗时口径一致性：只有 GAMP 臂单独埋点了分解；其余四臂 prep 必须为 NaN。
    uamp_idx = setdiff(1:nA, igamp);
    is_gamp_row = strcmp(armct, arms{igamp});
    prep_t = local_truth(Tt.prep_split_available, 'fc_timing.prep_split_available');
    prep_ok = sum(is_gamp_row) == nS && all(prep_t(is_gamp_row)) && ...
        ~any(prep_t(~is_gamp_row));
    prep_isnan = isnan(CPRP(:, uamp_idx));
    prep_nan_ok = all(prep_isnan(:));
    assert(prep_ok, 'U5F3:PREP_FLAG', ...
        'fc_timing prep_split_available disagrees with the GAMP-engine arm registry');
    assert(prep_nan_ok, 'U5F3:PREP_NAN', ...
        'non-GAMP arms must report mean_cost_prep_s = NaN (decomposition not instrumented)');
    chk = local_add(chk, 'timing_prep_split_flag', prep_ok && prep_nan_ok, '');

    % OVERALL 与逐 SNR 的一致性（caliber a：等权单元下 OVERALL = 逐 SNR 均值）。
    ovok = true; ovmax = 0;
    for a = 1:nA
        io = find(strcmp(armco, arms{a}));
        d = abs(To.a_overall(io) - mean(VA(:, a)));
        ovmax = max(ovmax, d);
        ovok = ovok && d <= 1e-9;
    end
    fprintf('U5F3 overall-vs-persnr caliber a max dev = %.3g dB (tol 1e-9)\n', ovmax);
    chk = local_add(chk, 'overall_matches_persnr_caliber_a', ovok, '');

    % ---- identity statement (verbatim on all three figures) ---------------
    % 旧的"五条曲线共用同一种 UAMP 似然"式表述已在 GAMP 改版后失效，**不得复用**；
    % 下面对应的结构断言用"计数"表达，不把该旧句写进任何产物。
    NL = newline;
    NOTE = strjoin({ ...
        '身份：GMD 曲线使用 GMD 分解 + 双模块 GAMP（gmd_two_module_v5361），不使用统一 UAMP 似然；其余四条曲线使用统一 UAMP 似然。', ...
        'BG+MRF 为忠实实现；PC-SBL / HB-VBI / E-SBL 为所列算法先验在 UAMP 下的派生适配，不是原算法完整实现。', ...
        sprintf('本图数据来自本次正式配对运行（%s）的统计表；未使用任何合成数据。', run_id), ...
        '耗时为算法调用端到端耗时（含 GMD 分解；排除数据生成、统计与绘图）；外层次数相同不等于计算量相同。'}, NL);
    assert(~contains(NOTE, '均为'), 'U5F3:NOTE_STALE', ...
        'identity statement still contains the withdrawn all-UAMP wording');
    assert(numel(strfind(NOTE, '统一 UAMP 似然')) == 2, 'U5F3:NOTE_STRUCTURE', ...
        'identity statement must mention the UAMP likelihood exactly twice (once negated, once affirmative)');
    YFONT = 'Microsoft YaHei';
    chk = local_add(chk, 'note_no_stale_wording', ...
        ~contains(NOTE, '均为') && numel(strfind(NOTE, '统一 UAMP 似然')) == 2, '');

    % ---- figure set --------------------------------------------------------
    RESERVED = {'fig_v599u5_r3_gamp_gain_vs_bgmrf', 'fig_v599u5_fixednames_main_nmse_a', ...
        'fig_v599u5_fixednames_main_nmse_b', 'fig_v599u5_v2r1_main_nmse_a', ...
        'fig_v599u5_v2r1_main_nmse_b', 'fig_v599u5_main_nmse_a', 'fig_v599u5_main_nmse_b'};
    TAGS = {'fig_full_r3_nmse_a', 'fig_full_r3_nmse_b', 'fig_full_r3_time'};
    TITLES = { ...
        'Full five-arm comparison: NMSE vs SNRp, caliber a (per-channel dB, then averaged)', ...
        'Full five-arm comparison: NMSE vs SNRp, caliber b (linear average, then dB)', ...
        'Full five-arm comparison: end-to-end algorithm-call time per solve vs SNRp (log scale)'};
    TITLEKEY = {'caliber a', 'caliber b', 'time'};
    YLABS = {'NMSE (dB), caliber a', 'NMSE (dB), caliber b', ...
        'mean end-to-end algorithm-call time per solve (s; log scale)'};
    YLABKEY = {'NMSE (dB), caliber a', 'NMSE (dB), caliber b', 'algorithm-call time'};
    PFX = {'nmse_a', 'nmse_b', 'time'};
    for k = 1:3
        assert(~any(strcmp(TAGS{k}, RESERVED)), 'U5F3:TAG_COLLISION', ...
            'figure tag collides with an existing figure family: %s', TAGS{k});
    end
    % Row order of every curve CSV: arm-major, SNR-minor (same as the source
    % tables). ARMORD/SNRORD are the column-major flattening of the matching
    % nS x nA row-label matrices, i.e. exactly the CSV row order.
    ARMORD = repmat(reshape(string(arms), 1, nA), nS, 1);
    SNRORD = repmat(snrs(:), 1, nA);
    ARMORD = ARMORD(:); SNRORD = SNRORD(:);
    MV = {VA, VB, CM}; ML = {LA, LB, CM}; MH = {HA, HB, CP95};

    % ---- curve CSVs (machine-readable numbers behind every figure) --------
    SRC_A = 'fc_per_snr.csv'; SRC_T = 'fc_timing.csv';
    for k = 1:2
        Y = MV{k}; LO = ML{k}; HI = MH{k};
        CC = cell(nS * nA, 9); r = 0;
        for a = 1:nA
            for s = 1:nS
                r = r + 1;
                CC(r, :) = {arms{a}, names{a}, engines{a}, snrs(s), Y(s, a), ...
                    LO(s, a), HI(s, a), CI_TYPE, SRC_A};
            end
        end
        Tc = cell2table(CC, 'VariableNames', {'arm', 'display_name', 'engine', ...
            'snrp_dB', 'value', 'lo', 'hi', 'ci_type', 'source_table'});
        csvn = sprintf('curve_nmse_%c_r3.csv', char(96 + k));
        writetable(Tc, fullfile(out, csvn));
        Tr = local_read_csv(fullfile(out, csvn));
        % CSV rows are arm-major (nS rows per arm), which is exactly the
        % column-major order of the nS x nA matrix: reshape back without a flip.
        Vrt = reshape(Tr.value, nS, nA);
        Lrt = reshape(Tr.lo, nS, nA);
        Hrt = reshape(Tr.hi, nS, nA);
        rt = height(Tr) == nS * nA && ...
            max(abs(Vrt(:) - Y(:))) <= 1e-10 && ...
            max(abs(Lrt(:) - LO(:))) <= 1e-10 && ...
            max(abs(Hrt(:) - HI(:))) <= 1e-10 && ...
            isequal(string(Tr.arm(:)), ARMORD) && ...
            isequal(string(Tr.snrp_dB(:)), string(SNRORD)) && ...
            all(string(Tr.ci_type(:)) == string(CI_TYPE));
        assert(rt, 'U5F3:CSV_ROUNDTRIP', ...
            '%s does not read back consistently (values/ci_type)', csvn);
        chk = local_add(chk, sprintf('%s_csv_roundtrip', PFX{k}), rt, '');
    end
    NOTE_G = ['GMD decomposition IS included in mean_cost_s (cost_prep_s separately ' ...
        'instrumented); end-to-end algorithm call excluding data generation; statistics and plotting.'];
    NOTE_U = ['No separate decomposition step; cost_prep_s is NaN (not separately ' ...
        'instrumented); mean_cost_s is the end-to-end algorithm call excluding data ' ...
        'generation; statistics and plotting.'];
    CC = cell(nS * nA, 9); r = 0;
    for a = 1:nA
        for s = 1:nS
            r = r + 1;
            if a == igamp, nt = NOTE_G; else, nt = NOTE_U; end
            CC(r, :) = {arms{a}, names{a}, engines{a}, snrs(s), CM(s, a), ...
                CMED(s, a), CP95(s, a), local_truth(Tt.prep_split_available( ...
                find(strcmp(armct, arms{a}) & Tt.snrp_dB == snrs(s))), 'prep_split_available'), nt};
        end
    end
    Tt3 = cell2table(CC, 'VariableNames', {'arm', 'display_name', 'engine', ...
        'snrp_dB', 'mean_cost_s', 'median_cost_s', 'p95_cost_s', ...
        'prep_split_available', 'note'});
    writetable(Tt3, fullfile(out, 'curve_time_r3.csv'));
    Tr = local_read_csv(fullfile(out, 'curve_time_r3.csv'));
    Mrt = reshape(Tr.mean_cost_s, nS, nA);
    Drt = reshape(Tr.median_cost_s, nS, nA);
    Prt = reshape(Tr.p95_cost_s, nS, nA);
    rt = height(Tr) == nS * nA && ...
        max(abs(Mrt(:) - CM(:))) <= 1e-10 && ...
        max(abs(Drt(:) - CMED(:))) <= 1e-10 && ...
        max(abs(Prt(:) - CP95(:))) <= 1e-10 && ...
        isequal(string(Tr.arm(:)), ARMORD) && ...
        isequal(string(Tr.snrp_dB(:)), string(SNRORD));
    assert(rt, 'U5F3:CSV_ROUNDTRIP', 'curve_time_r3.csv does not read back consistently');
    chk = local_add(chk, 'time_csv_roundtrip', rt, '');
    fprintf('U5F3 wrote curve_nmse_a_r3.csv / curve_nmse_b_r3.csv / curve_time_r3.csv\n');

    % ---- the three figures -------------------------------------------------
    for k = 1:3
        Y = MV{k}; LO = ML{k}; HI = MH{k};
        pfx = PFX{k};
        fig = figure('Visible', 'off', 'Position', [60 60 1180 820], ...
            'Color', 'w', 'Name', TAGS{k});
        % Explicit axes rectangle: the bottom 0.26 is reserved for the tick
        % labels + xlabel + the identity textbox, so the statement can never
        % overlap the axis labels (an earlier round shipped a figure where it
        % did; verified here by inspecting the rendered PNG).
        ax = axes('Parent', fig, 'Units', 'normalized', ...
            'Position', [0.085 0.260 0.880 0.655]);
        hold(ax, 'on'); grid(ax, 'on');
        hs = gobjects(1, nA);
        for a = 1:nA
            [col, mls] = local_arm_style(a);
            if k == 3
                hs(a) = plot(ax, snrs, Y(:, a), ['-' mls], 'Color', col, ...
                    'LineWidth', 1.6, 'MarkerSize', 7, 'MarkerFaceColor', col, ...
                    'DisplayName', names{a});
            else
                hs(a) = errorbar(ax, snrs, Y(:, a), Y(:, a) - LO(:, a), ...
                    HI(:, a) - Y(:, a), ['-' mls], 'Color', col, 'LineWidth', 1.6, ...
                    'MarkerSize', 6, 'DisplayName', names{a});
            end
        end
        if k == 3
            set(ax, 'YScale', 'log');
        end
        set(ax, 'XTick', snrs, ...
            'XTickLabel', arrayfun(@(x) sprintf('%g', x), snrs, 'UniformOutput', false), ...
            'XLim', [min(snrs) - 1.5, max(snrs) + 1.5], 'FontSize', 11);
        xlabel(ax, 'SNRp (dB)', 'FontSize', 12);
        ylabel(ax, YLABS{k}, 'FontSize', 12);
        title(ax, TITLES{k}, 'FontSize', 12, 'FontWeight', 'bold');
        lg = legend(ax, hs, 'Location', 'best', 'FontSize', 10);
        annotation(fig, 'textbox', [0.020 0.008 0.960 0.150], 'String', NOTE, ...
            'FontName', YFONT, 'FontSize', 10, 'Interpreter', 'none', ...
            'EdgeColor', [0.6 0.6 0.6], 'HorizontalAlignment', 'left', ...
            'VerticalAlignment', 'top', 'FitBoxToText', 'off');

        % ---- object-level checks, read back from the handles ---------------
        for a = 1:nA
            [col, ~, mnm] = local_arm_style(a);
            e = hs(a);
            p = sprintf('%s_arm%d', pfx, a);
            chk = local_add(chk, [p '_npoints7'], numel(e.XData) == nS, '');
            chk = local_add(chk, [p '_xdata'], numel(e.XData) == nS && ...
                max(abs(e.XData(:) - snrs(:))) <= 1e-10, '');
            chk = local_add(chk, [p '_ydata'], numel(e.YData) == nS && ...
                max(abs(e.YData(:) - Y(:, a))) <= 1e-10, '');
            if k == 3
                chk = local_add(chk, [p '_no_errorbars'], ...
                    ~isprop(e, 'YNegativeDelta') || ...
                    (isempty(e.YNegativeDelta) && isempty(e.YPositiveDelta)), '');
            else
                chk = local_add(chk, [p '_negdelta'], numel(e.YNegativeDelta) == nS && ...
                    max(abs(e.YNegativeDelta(:) - (Y(:, a) - LO(:, a)))) <= 1e-10, '');
                chk = local_add(chk, [p '_posdelta'], numel(e.YPositiveDelta) == nS && ...
                    max(abs(e.YPositiveDelta(:) - (HI(:, a) - Y(:, a)))) <= 1e-10, '');
            end
            chk = local_add(chk, [p '_color'], numel(e.Color) == 3 && ...
                max(abs(e.Color(:) - col(:))) <= 1e-10, '');
            chk = local_add(chk, [p '_marker'], ischar(e.Marker) && strcmp(e.Marker, mnm), '');
            chk = local_add(chk, [p '_displayname'], ischar(e.DisplayName) && ...
                strcmp(e.DisplayName, names{a}), '');
        end
        nax = numel(findall(fig, 'Type', 'axes'));
        chk = local_add(chk, [pfx '_single_axes'], nax == 1, '');
        if k == 3
            nser = numel(findall(ax, 'Type', 'line'));
        else
            nser = numel(findall(ax, '-class', 'matlab.graphics.chart.primitive.ErrorBar'));
        end
        chk = local_add(chk, [pfx '_series_count'], nser == nA, '');
        chk = local_add(chk, [pfx '_xticks7'], isequal(ax.XTick(:)', snrs), '');
        tb = findall(fig, '-isa', 'matlab.graphics.shape.TextBox');
        verbatim = false;
        for q = 1:numel(tb)
            s = tb(q).String;
            if iscell(s), s = strjoin(s(:)', NL); end
            s = char(s);
            if isequal(unicode2native(s, 'UTF-8'), unicode2native(NOTE, 'UTF-8'))
                verbatim = true;
            end
        end
        chk = local_add(chk, [pfx '_note_verbatim_bytes'], verbatim, '');
        chk = local_add(chk, [pfx '_note_single_textbox'], numel(tb) == 1, '');
        chk = local_add(chk, [pfx '_note_font'], ...
            any(strcmp({tb.FontName}, YFONT)), '');
        chk = local_add(chk, [pfx '_note_interpreter_none'], ...
            all(strcmp({tb.Interpreter}, 'none')), '');
        ttl = string(ax.Title.String);
        chk = local_add(chk, [pfx '_title_words'], ...
            numel(ttl) == 1 && contains(ttl, TITLEKEY{k}) && contains(ttl, 'SNRp'), '');
        chk = local_add(chk, [pfx '_xlabel_words'], ...
            contains(string(ax.XLabel.String), 'SNRp'), '');
        chk = local_add(chk, [pfx '_ylabel_words'], ...
            contains(string(ax.YLabel.String), YLABKEY{k}), '');
        chk = local_add(chk, [pfx '_legend_names'], ...
            isequal(reshape(string(lg.String(:)), 1, []), reshape(string(names), 1, [])), '');

        pngp = fullfile(out, [TAGS{k} '.png']);
        pdfp = fullfile(out, [TAGS{k} '.pdf']);
        figp = fullfile(out, [TAGS{k} '.fig']);
        exportgraphics(fig, pngp, 'Resolution', 200);
        exportgraphics(fig, pdfp, 'ContentType', 'vector');
        savefig(fig, figp);
        chk = local_add(chk, [pfx '_png_exists'], exist(pngp, 'file') == 2 && ...
            dir(pngp).bytes > 0, '');
        chk = local_add(chk, [pfx '_pdf_exists'], exist(pdfp, 'file') == 2 && ...
            dir(pdfp).bytes > 0, '');
        chk = local_add(chk, [pfx '_fig_exists'], exist(figp, 'file') == 2 && ...
            dir(figp).bytes > 0, '');
        close(fig);
        fprintf('U5F3 wrote %s.{png,pdf,fig}\n', TAGS{k});
    end

    % ---- object-check ledger ------------------------------------------------
    cpath = fullfile(out, 'object_checks_full_r3.csv');
    fid = fopen(cpath, 'w');
    assert(fid > 0, 'U5F3:IO', 'cannot open the object-check ledger: %s', cpath);
    fprintf(fid, 'check,verdict\n');
    for i = 1:size(chk, 1)
        fprintf(fid, '%s,%s\n', chk{i, 1}, chk{i, 2});
    end
    fclose(fid);
    nchk = size(chk, 1);
    nfail = sum(strcmp(chk(:, 2), 'FAIL'));
    nm = chk(:, 1);
    assert(numel(unique(nm)) == numel(nm), 'U5F3:LEDGER', ...
        'object-check names must be unique (%d rows, %d unique)', ...
        numel(nm), numel(unique(nm)));
    has_comma = cellfun(@(s) contains(s, ','), nm);
    assert(~any(has_comma), 'U5F3:LEDGER', ...
        'object-check names must not contain commas (they are CSV fields)');
    if nfail > 0
        fprintf('OBJECT_CHECKS_FULL_R3 FAILED rows:\n');
        for i = 1:nchk
            if strcmp(chk{i, 2}, 'FAIL')
                fprintf('  FAIL %s\n', chk{i, 1});
            end
        end
    end
    fprintf('OBJECT_CHECKS_FULL_R3 total=%d fail=%d\n', nchk, nfail);
    fprintf('NOTE_STRING_BEGIN\n%s\nNOTE_STRING_END\n', NOTE);
    if nfail == 0
        fprintf('=== V599_FULL_COMPARE_FIGS_PASS ===\n');
    else
        fprintf('V599_FULL_COMPARE_FIGS_FAIL\n');
        error('U5F3:OBJECT_CHECKS', '%d object check(s) failed', nfail);
    end
catch err
    fprintf('U5F3_ABORT [%s]: %s\n', err.identifier, err.message);
    diary('off');
    rethrow(err);
end
diary('off');

% ============================== local functions =============================
function [c, mls, mname, n] = local_arm_style(idx)
% Display style of arm idx (1..n). The five-arm list itself is NOT here: arm
% keys / display names / engines come from config/arm_identity_v2r1.m. The
% palette and markers are inherited verbatim from the sibling figure script
% common/figs_fixednames_r1.m so that these full-compare curves and the gain
% figures use one consistent visual identity.
%   c     = RGB triple
%   mls   = marker for a LineSpec ('-' + mls)
%   mname = what MATLAB reports back in handle.Marker. Measured on R2023b
%           (2026-10-09): 's' and 'd' are normalised to 'square' / 'diamond',
%           while 'o', '+', '^' are reported unchanged. The object check must
%           compare against the REPORTED name, otherwise arms 2 and 5 fail.
COLORS = [0.8500 0.3250 0.0980; 0.0000 0.4470 0.7410; 0.9290 0.6940 0.1250; ...
          0.4940 0.1840 0.5560; 0.4660 0.6740 0.1880];
MARK_LS = {'o', 's', '+', '^', 'd'};
MARK_NM = {'o', 'square', '+', '^', 'diamond'};
assert(idx >= 1 && idx <= size(COLORS, 1), 'U5F3:STYLE_INDEX', ...
    'arm index %d is outside the registered display style table', idx);
c = COLORS(idx, :);
mls = MARK_LS{idx};
mname = MARK_NM{idx};
n = size(COLORS, 1);
end

function p = local_canon(p)
p = char(java.io.File(p).getCanonicalPath());
end

function T = local_read_csv(p)
% CSV reader with the delimiter pinned to comma.
% Do NOT use a bare readtable here: MATLAB's delimiter sniffing picks ')' for
% fc_timing.csv / fc_per_snr.csv, because the registered inner-budget text
% contains "outer<=30 (Tmax)" and the quoted field "inner TA=10,TB=10" also
% contains commas. Measured on this machine (2026-10-09): sniffed delimiter
% = ')' -> the whole table collapsed to one row of Var1..Var43 and the 'arm'
% column disappeared. Pinning the comma delimiter reads 35 x 14 correctly.
T = readtable(p, 'FileType', 'text', 'Delimiter', ',', 'TextType', 'string');
end

function local_require_cols(T, need, fname)
v = T.Properties.VariableNames;
for k = 1:numel(need)
    assert(ismember(need{k}, v), 'U5F3:SCHEMA_COLS', ...
        '%s is missing the required column %s', fname, need{k});
end
end

function b = local_truth(v, ctx)
% Accept the plausible encodings of a boolean column (logical / 0-1 / true-false).
if islogical(v)
    b = v;
    return;
end
if isnumeric(v)
    assert(all(ismember(v(:), [0 1])), 'U5F3:BOOL_ENCODING', ...
        '%s: numeric boolean column holds values outside {0,1}', ctx);
    b = (v ~= 0);
    return;
end
if iscell(v) || isstring(v)
    s = lower(strtrim(string(v)));
    b = s == "true" | s == "t" | s == "yes" | s == "y" | s == "1";
    ok = b | s == "false" | s == "f" | s == "no" | s == "n" | s == "0";
    assert(all(ok), 'U5F3:BOOL_ENCODING', ...
        '%s: unrecognised boolean encoding (sample: %s)', ctx, char(s(1)));
    return;
end
error('U5F3:BOOL_ENCODING', '%s: unsupported boolean column class %s', ctx, class(v));
end

function u = local_armset(v)
% Sorted COLUMN cellstr of the DISTINCT arm keys (isequal compares shapes).
u = unique(sort(cellstr(string(v(:)))));
end

function c = local_add(c, name, ok, detail)
% Append one object-check row (check, verdict).
if nargin < 4, detail = ''; end
if ok
    v = 'PASS';
else
    v = 'FAIL';
    if ~isempty(detail)
        fprintf('U5F3 check FAIL %s : %s\n', name, detail);
    end
end
c(end + 1, :) = {name, v};
end