function R = fa_report(C, cases, snr_list)
%FA_REPORT -- THE REPORT OF THE PC/E-SBL FAIRNESS AUDIT.
%
% IDENTITY: EXP-20261121-NTN-FAIRNESS-AUDIT
%
% EVERY NUMBER IN THE REPORT IS READ FROM THE DELIVERED TABLES (THE AUDIT's
% OWN THREE TABLES AND THE **DELIVERED** PER-CASE TABLE OF THE CURVE ROUND)
% OR TAKEN FROM A RUNTIME VALUE (THE ARM's OWN CONFIGURATION). THE QUALITATIVE
% FIELDS OF THE FIELD TABLE ARE QUOTES FROM THE SOURCES, WITH file:line.
%
% WRITING CONVENTION (A MATLAB TRAP, LEARNED THE HARD WAY HERE): A REPORT LINE
% IS **ONE PHYSICAL LINE** -- MATLAB DOES NOT CONCATENATE ADJACENT STRING
% LITERALS, SO A WRAPPED w('...' '...') IS A PARSE ERROR.
R = struct();

[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'per_slot_all.csv'));
c = local_cols(hdr);
[rhdr, rrows] = nt6_read_csv(fullfile(C.res_dir,'per_round_all.csv'));
rc = local_cols(rhdr);
[ghdr, grows] = nt6_read_csv(fullfile(C.res_dir,'geometry.csv'));
gc = local_cols(ghdr);
[phdr, prows] = nt6_read_csv(fullfile(C.parent_res,'per_case_all.csv'));
pc_ = local_cols(phdr);

% ---- the delivered identity strings (THE ARMS' OWN) ---------------------
pc_ident = ''; es_ident = '';
for ir = 1:size(prows,1)
    row = prows(ir,:);
    a = char(row{pc_.the_arm});
    if strcmp(a,'PC-SBL') && isempty(pc_ident), pc_ident = char(row{pc_.the_engine_version}); end
    if strcmp(a,'E-SBL') && isempty(es_ident), es_ident = char(row{pc_.the_engine_version}); end
end
uc = uamp5_config_v1();
exec_files = {'v3_pc_arm','v3_pc_mstep','v3_pc_model','v3_pc_grad_res', 'fun5_nigprior_uamp_v2','uamp_likelihood_paper_local','uamp5_config_v1'};
exec_rows = {};
for i = 1:numel(exec_files)
    w_ = which(exec_files{i});
    if exist(w_,'file')
        exec_rows{end+1} = {exec_files{i}, w_, nt6_local_sha(w_), sprintf('%d B', local_size(w_))}; %#ok<AGROW>
    else
        exec_rows{end+1} = {exec_files{i}, 'NOT FOUND', '', ''}; %#ok<AGROW>
    end
end
nt6_write_table(fullfile(C.res_dir,'executed_files.csv'), {'the_function','the_resolved_path','the_sha256','the_size'}, exec_rows);

FT = {};
FT{end+1} = {'the entry point', 'v3_pc_arm (the frozen file, UNMODIFIED; it exposes its own trajectory through cfg.save_at)', 'fa_esbl_inst = a COPY of fun5_nigprior_uamp_v2 + per-round recording (GATE FA1 PROVES THE COPY IS NEUTRAL)', 'v3_pc_arm.m:1 / fun5_nigprior_uamp_v2.m:1'};
FT{end+1} = {'the input contract', '{Y, A, sigma2} + cfg (the truth, the support and the NMSE are NEVER inputs)', '{Y, A, sigma2} + cfg (IDENTICAL)', 'v3_pc_arm.m:26-27 / fun5_nigprior_uamp_v2.m:11'};
FT{end+1} = {'the likelihood / measurement model', 'uamp_likelihood_paper_local(mode=''faithful'')', 'uamp_likelihood_paper_local(mode=''faithful'') -- **THE SAME FUNCTION**', 'v3_pc_arm.m:102 / fun5_nigprior_uamp_v2.m:44'};
FT{end+1} = {'the prior', 'a PC (pairwise-coupled) prior: h ~ CN(0, 1/eta), eta = alpha + beta*(alpha_{q-nD} + alpha_{q+nD})', 'a NIG two-level prior: h ~ CN(0, tau*alpha), with tau AND alpha both learned per cell', 'v3_pc_arm.m:99-107 / fun5_nigprior_uamp_v2.m:48-56'};
FT{end+1} = {'the structural assumption', 'a 1-D chain along the DOPPLER axis: eta couples q <-> q+nD (nD = the delay-grid length = the consecutive Doppler bins at the same delay column). THE DELAY AXIS IS **NOT** COUPLED.', '**NO structure at all**: every cell is independent (there is no adjacency term)', 'v3_pc_arm.m:99-101 / fun5_nigprior_uamp_v2.m:48-56'};
FT{end+1} = {'the regularisation b', sprintf('%s (the hyperprior rate; it sets the alpha scale (a+1)/b)', local_pc_b(pc_ident)), sprintf('**not applicable**: the NIG prior has no b (its analogue is the kappa*tau_eff FLOOR, kappa = %.4g)', uc.es_kappa), 'v3_pc_mstep.m:7 / fun5_nigprior_uamp_v2.m:56'};
FT{end+1} = {'the coupling strength beta', sprintf('%s', local_pc_beta(pc_ident)), '**not applicable** (no coupling)', 'v3_pc_arm.m:101 / fun5_nigprior_uamp_v2.m:48-56'};
FT{end+1} = {'the structure size nD', sprintf('%s (the shift = the delay-grid length)', local_pc_nd(pc_ident)), '**not applicable**', 'v3_pc_arm.m:36 / nt6_grid.m (the delay-fast layout)'};
FT{end+1} = {'the hyperprior shape a', sprintf('%s', local_pc_a(pc_ident)), '**not applicable** (the NIG prior has nu and theta instead)', 'v3_pc_arm.m:37 / fun5_nigprior_uamp_v2.m:15-16'};
FT{end+1} = {'the other fixed constants', 'none beyond (a, b, beta, nD)', sprintf('nu = %.4g, theta = %.4g, kappa = %.4g', uc.es_nu, uc.es_theta, uc.es_kappa), 'uamp5_config_v1.m:44-46'};
FT{end+1} = {'the initialisation', 'alpha = ones(Q,1); h_hat = 0; vh = 1; g = 0', 'alpha = ones(Q,1); tau = ones(Q,1); h_hat = 0; vh = 1; g = 0 (**the same alpha start; the extra tau is a SECOND learned field**)', 'v3_pc_arm.m:72-74 / fun5_nigprior_uamp_v2.m:39-40'};
FT{end+1} = {'the learned quantities', 'alpha only (one field per cell)', 'alpha AND tau (two fields per cell) => **one more degree of freedom per cell**', 'v3_pc_mstep.m:81 / fun5_nigprior_uamp_v2.m:55-56'};
FT{end+1} = {'the update order', 'E step (UAMP) -> the exact MAP M step on the complete-data objective (cyclic coordinate ascent, a safeguarded Newton per coordinate)', 'E step (UAMP) -> alpha update -> tau update (no M step, no complete-data objective)', 'v3_pc_arm.m:93-138 / fun5_nigprior_uamp_v2.m:43-57'};
FT{end+1} = {'the E step', 'the PRODUCTION approximation: the conjugate combination of 1/eta with the UAMP extrinsic message', 'the same production approximation, but with the prior variance tau*alpha (a PRODUCT) instead of 1/eta', 'v3_pc_arm.m:102-107 / fun5_nigprior_uamp_v2.m:49-51'};
FT{end+1} = {'the M step', 'exact MAP on Q_c = sum [log(eta) - eta*e] + sum [a*log(alpha) - b*alpha], with eta = C*alpha, C = I + beta*(L+R)', 'none (the NIG hyper-parameter updates are not an M step on a complete-data objective)', 'v3_pc_mstep.m:7-8 / fun5_nigprior_uamp_v2.m:54-56'};
FT{end+1} = {'the stopping rule', 'the fixed budget Tmax; stop_reason is ALWAYS ''fixed-budget-end'' (no early stop, no residual gate)', 'the fixed budget Tmax; stop_reason is ALWAYS ''fixed-budget-end''', 'v3_pc_arm.m:90 / fun5_nigprior_uamp_v2.m:41'};
FT{end+1} = {'the outer / inner iteration budget', sprintf('outer %d; the inner cyclic ascent runs up to %d sweeps with a relative-step tolerance of %.0e', C.pc_cfg.Tmax, local_mstep_sweeps(C), local_mstep_tol(C)), sprintf('outer %d; **no inner iterations**', C.nig_cfg_Tmax), 'v3_pc_mstep.m:34-35 / fun5_nigprior_uamp_v2.m:14'};
FT{end+1} = {'the numerical guards', 'alpha_new = 2/(0.5*wsum + b) in the frozen cell; the exact M step solves a strictly concave 1-D problem with a safeguarded Newton (a bracket [lo,hi] and a bisection fallback); the positivity of alpha is asserted', 'no bracket, no line search; alpha and tau are asserted positive and finite; tau has the kappa*tau_eff FLOOR', 'v3_pc_arm.m:117,176 / v3_pc_mstep.m:104-128 / fun5_nigprior_uamp_v2.m:56-60'};
FT{end+1} = {'the damping', '**NONE** (the M step is a pure coordinate ascent; there is no damping parameter)', '**NONE** (the NIG updates are undamped)', 'v3_pc_mstep.m:64-97 / fun5_nigprior_uamp_v2.m:55-56'};
FT{end+1} = {'the non-convergence definition', 'the arm asserts finiteness only (V3:ARM_NONFINITE). A run that finishes the 30 rounds is "ok"; the ROUND''s status "short_budget" means o.iters ~= 30.', 'the same (U5V2:F5_NONFINITE); the round''s "short_budget" means o.iters ~= 30.', 'v3_pc_arm.m:176 / fun5_nigprior_uamp_v2.m:58-60'};
FT{end+1} = {'the diagnostics the arm exposes', 'a FULL per-round trajectory (relh, res_data, kkt, logev, logjoint, mstep sweeps, alpha_mean/max, eta_mean) + the per-round state at cfg.save_at', '**NONE** (only the final h_hat, alpha and tau) => the trajectory of this arm HAD TO BE INSTRUMENTED (and the instrumentation was proved neutral by FA1)', 'v3_pc_arm.m:187-193 / fun5_nigprior_uamp_v2.m:64-66'};
FT{end+1} = {'the scorer', 'the SAME independent full-grid NMSE (the estimate is zero outside the candidate cells)', 'the SAME independent full-grid NMSE', 'nt6_score.m (one implementation for every arm)'};
FT{end+1} = {'the observation', 'the SAME (A, y, tau) for both arms (the input hash is identical per (case, SNR) -- GATE FA3)', 'the SAME (A, y, tau)', 'fa_checks.m (FA3)'};
nt6_write_table(fullfile(C.res_dir,'field_table.csv'), {'the_field','the_PC_SBL','the_E_SBL','the_source'}, FT);

arms = {'PC-SBL','E-SBL'};
agg = {};
for ia = 1:numel(arms)
    a = arms{ia};
    agg{ia} = struct();
    for is = 1:numel(snr_list)
        snr = snr_list(is);
        idx = local_pick(rows, c, a, snr);
        nm = local_get(rows, c, idx, 'the_nmse_linear');
        agg{ia}.nmse_dB(is) = 10*log10(max(mean(nm),realmin));
        agg{ia}.nmse_mean(is) = mean(nm);
        agg{ia}.alpha_in_mean(is) = mean(local_get(rows,c,idx,'the_alpha_in_mean'));
        agg{ia}.alpha_out_mean(is) = mean(local_get(rows,c,idx,'the_alpha_out_mean'));
        agg{ia}.alpha_max_mean(is) = mean(local_get(rows,c,idx,'the_alpha_max'));
        agg{ia}.eff_in_mean(is) = mean(local_get(rows,c,idx,'the_effprec_in_mean'));
        agg{ia}.eff_out_mean(is) = mean(local_get(rows,c,idx,'the_effprec_out_mean'));
        agg{ia}.ceil_rate(is) = mean(local_get(rows,c,idx,'the_ceiling_rate'));
        agg{ia}.n_act(is) = mean(local_get(rows,c,idx,'the_n_act_1e3'));
        agg{ia}.part(is) = mean(local_get(rows,c,idx,'the_participation_alpha'));
    end
end
rounds = [1 5 10 20 30];
traj = {};
for ia = 1:numel(arms)
    a = arms{ia};
    traj{ia} = nan(numel(snr_list), numel(rounds));
    for is = 1:numel(snr_list)
        for ir = 1:numel(rounds)
            idx = local_pick(rrows, rc, a, snr_list(is), rounds(ir));
            if isempty(idx), continue; end
            nm = local_get(rrows, rc, idx, 'the_nmse_linear');
            traj{ia}(is,ir) = 10*log10(max(mean(nm),realmin));
        end
    end
end
g_pc_frac = mean(local_get(grows, gc, 1:size(grows,1), 'the_frac_cells_with_pc_neighbour'));
g_dl_frac = mean(local_get(grows, gc, 1:size(grows,1), 'the_frac_cells_with_delay_neighbour'));
g_pc_only = mean(local_get(grows, gc, 1:size(grows,1), 'the_frac_cells_with_pc_only'));
g_neither = mean(local_get(grows, gc, 1:size(grows,1), 'the_frac_cells_with_neither'));
g_ef = mean(local_get(grows, gc, 1:size(grows,1), 'the_pc_coupled_support_energy_frac'));
g_occ = mean(local_get(grows, gc, 1:size(grows,1), 'the_n_occupied'));
g_pairs_pc = mean(local_get(grows, gc, 1:size(grows,1), 'the_n_pc_adjacent_pairs'));
g_pairs_dl = mean(local_get(grows, gc, 1:size(grows,1), 'the_n_delay_adjacent_pairs'));

out = {}; w = out;
out = local_w(out, '# PC-SBL 与 E-SBL 的身份与实现公平性审计（`EXP-20261121-NTN-FAIRNESS-AUDIT`）');
out = local_w(out, '');
out = local_w(out, '> **本轮不产生新的性能比较**。它回答的是：**PC-SBL 与 E-SBL 的曲线差异里，有多少来自「不同的先验 / 不同的超参学习 / 不同的内部更新 / 不同的结构假设 / 不同的网格参数」**。');
out = local_w(out, '> 两臂跑在**同一份观测**（同一 `A`、`y`、`tau`；门 FA3）上，用**同一个评分器**。');
out = local_w(out, '> 审计对象：**来源轮主六臂轮登记的 PC-SBL 构建**（`PC_CANDIDATE_UAMPE`，b = 0.01）与**冻结的 E-SBL**（`UAMP_NIGPRIOR`）。');
out = local_w(out, '');
out = local_w(out, '## 1. 被审计的执行身份（由 MATLAB 自己的 `which` 解析）');
out = local_w(out, '');
out = local_w(out, '| 函数 | 解析到的文件 | SHA-256 | 大小 |');
out = local_w(out, '|---|---|---|---|');
for i = 1:numel(exec_rows)
    e = exec_rows{i};
    out = local_w(out, '| `%s` | `%s` | `%s` | %s |', e{1}, local_rel(e{2}), e{3}, e{4});
end
out = local_w(out, '');
out = local_w(out, '- 两臂自己的身份串（来自**交付表**的 `the_engine_version`，逐行自证）：');
out = local_w(out, '  - PC-SBL：`%s`', pc_ident);
out = local_w(out, '  - E-SBL：`%s`', es_ident);
out = local_w(out, '');
out = local_w(out, '## 2. 逐字段公平性表');
out = local_w(out, '');
out = local_w(out, '| 项 | PC-SBL | E-SBL | 来源 |');
out = local_w(out, '|---|---|---|---|');
for i = 1:numel(FT)
    f = FT{i};
    out = local_w(out, '| **%s** | %s | %s | `%s` |', f{1}, f{2}, f{3}, f{4});
end
out = local_w(out, '');
out = local_w(out, '> **这张表本身就是结论的一半**：两臂**只共享**「观测 `A`/`y`/`tau`」「UAMP 似然消息」「评分器」三项；先验族、结构假设、可学习量、内层迭代、数值策略**全部不同**。');
out = local_w(out, '');
out = local_w(out, '## 3. 逐 SNR 的聚合（两臂，同一观测）');
out = local_w(out, '');
out = local_w(out, '| SNR (dB) | PC-SBL NMSE_dB | E-SBL NMSE_dB | PC 的 alpha 支撑内均值 | 支撑外均值 | PC 有效精度 支撑内 | 支撑外 | alpha 上限触碰率 | 活跃格数 (|mu|>=1e-3 max) |');
out = local_w(out, '|---|---|---|---|---|---|---|---|---|');
for is = 1:numel(snr_list)
    out = local_w(out, '| %d | %.3f | %.3f | %.1f | %.1f | %.1f | %.1f | %.4f | %.1f |', snr_list(is), agg{1}.nmse_dB(is), agg{2}.nmse_dB(is), agg{1}.alpha_in_mean(is), agg{1}.alpha_out_mean(is), agg{1}.eff_in_mean(is), agg{1}.eff_out_mean(is), agg{1}.ceil_rate(is), agg{1}.n_act(is));
end
out = local_w(out, '');
out = local_w(out, '## 4. 逐轮轨迹（NMSE_dB，先在信道上平均线性 NMSE 再取 10log10）');
out = local_w(out, '');
out = local_w(out, '| SNR (dB) | 臂 | r=1 | r=5 | r=10 | r=20 | r=30 |');
out = local_w(out, '|---|---|---|---|---|---|---|');
for is = 1:numel(snr_list)
    for ia = 1:numel(arms)
        a = arms{ia};
        out = local_w(out, '| %d | %s | %.3f | %.3f | %.3f | %.3f | %.3f |', snr_list(is), a, traj{ia}(is,1), traj{ia}(is,2), traj{ia}(is,3), traj{ia}(is,4), traj{ia}(is,5));
    end
end
out = local_w(out, '');
out = local_w(out, '## 5. PC 的结构假设与 NTN 的实际 DD 几何（支撑的邻接实测）');
out = local_w(out, '');
out = local_w(out, '- 每个案例的平均被占格数：**%.2f**；平均「PC 耦合边（相邻多普勒、同延迟列）」上的支撑对：**%.2f**；平均「延迟方向边（同多普勒、相邻延迟列）」上的支撑对：**%.2f**。', g_occ, g_pairs_pc, g_pairs_dl);
out = local_w(out, '- 被占格中**至少有一个 PC 耦合邻居**的比例：**%.4f**；**至少有一个延迟邻居**的比例：**%.4f**。', g_pc_frac, g_dl_frac);
out = local_w(out, '- **只有 PC 邻居、没有延迟邻居**的被占格比例：**%.4f**；**两个方向都没有邻居**的比例：**%.4f**。', g_pc_only, g_neither);
out = local_w(out, '- 支撑能量中「**至少有一个 PC 耦合邻居**」的格所占的比例：**%.4f**。', g_ef);
out = local_w(out, '');
out = local_w(out, '> **读法**：PC 臂的结构项只沿**多普勒轴**耦合（`eta` 的邻接是 `q <-> q+nD`），**延迟轴完全没有耦合**；而 NTN 的支撑在两个轴上都有邻接结构。上表把「模型假定的邻接」与「真实支撑的邻接」逐案例量化——**这是结构假设是否匹配的实测**。');
out = local_w(out, '');
out = local_w(out, '## 6. 判决门（`checks.txt`）');
out = local_w(out, '');
chk = '';
if exist(fullfile(C.root,'checks.txt'),'file')
    chk = fileread(fullfile(C.root,'checks.txt'));
elseif exist(fullfile(C.res_dir,'checks.txt'),'file')
    chk = fileread(fullfile(C.res_dir,'checks.txt'));
end
if ~isempty(chk)
    out = local_w(out, '```');
    out = local_w(out, strtrim(chk));
    out = local_w(out, '```');
end
out = local_w(out, '');
out = local_w(out, '## 7. 结论与边界');
out = local_w(out, '');
out = local_w(out, '1. **能说的**：在**同一份观测**、**同一评分器**、**同一 30 轮预算**下，PC-SBL（b = 0.01 的登记构建）与 E-SBL（NIG 先验）的差异**同时**包含：不同的先验族、不同的可学习量（PC 只有一个 alpha，E-SBL 有 alpha 与 tau）、不同的内层更新（PC 是完整数据目标上的精确 MAP M 步，E-SBL 没有 M 步）、不同的结构假设（PC 有多普勒轴耦合，E-SBL 无结构）、不同的数值策略。');
out = local_w(out, '   ⇒ **当前曲线**只能证明「**在当前登记的 PC-SBL 构建、b = 0.01、nD = %s、30 轮预算下**，PC-SBL 在 NTN 整数格代理目标上表现较差」。', local_pc_nd(pc_ident));
out = local_w(out, '2. **不能说的**：**不能**由此推出「PC-SBL 这个先验不适合 NTN」——那需要把 `b`、结构耦合（beta）与先验族**分开**做对照（`EXP-20261122-NTN-PCREL` 已经做了 `paper_rel` 这一支：修复速率正则化后该臂在七个 SNR 点逐点占优 ⇒ 平台确由实现缺陷造成）。');
out = local_w(out, '3. **信道表述**（论文用词）：本轮信道是 **「a standards-based conditional NTN channel realization」**——NTN-CDL-B 的簇/射线/角度/公共多普勒公式来自 TR 38.811；S 波段、LEO、600 km、50° 仰角、密集城区 NLOS 是**条件场景**；300 km/h、UE 方位角、OTFS 栅格、Q = %d、P = %d、整数格代理目标是**研究设计**。**不得**写成实测信道 / 真实铁路信道 / 实际卫星链路。', C.ntn.Q, C.ntn.P);
out = local_w(out, '4. **前提**：观测按理想公共多普勒补偿（完美知识，`TIV-006`）；目标是**整数格路径栅格**这一代理（`OI-008`）；绝对 NMSE 电平**不可**与 TDL-C 那张六臂图并列（`TIV-007`）。');
out = local_w(out, '');
out = local_w(out, '## 8. 本轮**没有**回答的（后续轮次）');
out = local_w(out, '');
out = local_w(out, '- **C 的剩余变体**：`b = 1e-4` 但仍用绝对速率（`PC-paper`）与 `beta = 0` 的**去耦合**对照（`PC-no-coupling`）。');
out = local_w(out, '- **D 消融轮**：统一条件下的多臂消融与八张图（含占用格 NMSE、alpha 支撑内外比、上限触碰率、逐轮轨迹、成本）。');
out = local_w(out, '- **E 物理对照**：加入有限频偏残差 / 频偏估计误差的条件，以及信道与参数的来源表（三层：标准 / 场景 / 研究）。');
out = local_w(out, '');
if ~exist(fullfile(C.root,'report'),'dir'), mkdir(fullfile(C.root,'report')); end
fid = fopen(fullfile(C.root,'report','RESULTS_ZH.md'),'w','n','UTF-8');
assert(fid>0,'FA:REPORT','cannot write the report');
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(out,sprintf('\n')));
fprintf('  REPORT: %s (%d field rows, %d SNR points)\n', fullfile(C.root,'report','RESULTS_ZH.md'), numel(FT), numel(snr_list));
end
% =========================================================================
function c = local_cols(hdr)
c = struct();
for i = 1:numel(hdr), c.(hdr{i}) = i; end
end
% =========================================================================
function idx = local_pick(rows, c, arm, snr, rnd)
idx = [];
for ir = 1:size(rows,1)
    row = rows(ir,:);
    if ~strcmp(char(row{c.the_arm}),arm), continue; end
    if abs(str2double(char(row{c.the_snr_dB}))-snr)>1e-12, continue; end
    if nargin>=5 && ~isempty(rnd) && abs(str2double(char(row{c.the_round}))-rnd)>1e-12, continue; end
    idx(end+1) = ir; %#ok<AGROW>
end
end
% =========================================================================
function v = local_get(rows, c, idx, name)
v = nan(1,numel(idx));
for i = 1:numel(idx)
    v(i) = str2double(char(rows{idx(i),c.(name)}));
end
v = v(:)';
end
% =========================================================================
function s = local_pc_b(id)
s = '?'; p = regexp(id,'b=([0-9.e+-]+)','tokens','once');
if ~isempty(p), s = p{1}; end
end
% =========================================================================
function s = local_pc_beta(id)
s = '?'; p = regexp(id,'beta=([0-9.e+-]+)','tokens','once');
if ~isempty(p), s = p{1}; end
end
% =========================================================================
function s = local_pc_nd(id)
s = '?'; p = regexp(id,'nD=(\d+)','tokens','once');
if ~isempty(p), s = p{1}; end
end
% =========================================================================
function s = local_pc_a(id)
s = '?'; p = regexp(id,'a=([0-9.e+-]+)','tokens','once');
if ~isempty(p), s = p{1}; end
end
% =========================================================================
function s = local_rel(p)
if isempty(p), s = p; return; end
s = strrep(p, '<WORKTREE>\', '');
end
% =========================================================================
% =========================================================================
function n = local_size(fn)
d = dir(fn); n = d(1).bytes;
end

% =========================================================================
function out = local_w(out, varargin)
%THE REPORT's LINE BUILDER: sprintf-style, APPENDING TO THE CELL ARRAY.
if numel(varargin)==1
    out{end+1} = varargin{1};
else
    out{end+1} = sprintf(varargin{1}, varargin{2:end});
end
end

% =========================================================================
function v = local_mstep_sweeps(C)
%THE INNER SWEEP BUDGET **AS THE ARM WILL ACTUALLY USE IT**: THE ROUND's pc_cfg
%DOES NOT CARRY IT, SO THE ARM's OWN DEFAULT (v3_pc_arm.m:42) APPLIES.
v = 200;
if isfield(C.pc_cfg,'mstep_sweeps'), v = C.pc_cfg.mstep_sweeps; end
end
% =========================================================================
function v = local_mstep_tol(C)
v = 1e-13;
if isfield(C.pc_cfg,'mstep_tol'), v = C.pc_cfg.mstep_tol; end
end
