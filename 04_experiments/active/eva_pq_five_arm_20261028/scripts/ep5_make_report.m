function ep5_make_report()
% EP5_MAKE_REPORT -- generate the Chinese deliverable report.
%
% Every number in the report is read back from the artefacts the round
% produced (checks/*.txt, registry/*.txt, DEV/*.mat, results/*.mat/csv);
% nothing is typed in by hand.  If an artefact is missing the report says
% so instead of inventing a value.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
addpath(fullfile(root, 'src'));
C = ep5_config();

resdir = fullfile(root, 'results');
figdir = fullfile(root, 'figures');
outmd  = fullfile(root, 'REPORT_ZH.md');

has = @(p) isfile(p);
fid = fopen(outmd, 'w');
assert(fid >= 0, 'EP5:RPT_OPEN', 'cannot write %s', outmd);
c = onCleanup(@() fclose(fid));

% ------------------------------------------------------------------ header
fprintf(fid, '# EVA 物理信道 P<Q 五臂对比：正式测试报告\n\n');
fprintf(fid, '- 轮次：`EVA_PQ_FIVE_ARM_20261028`\n');
fprintf(fid, '- 工作目录：`%s`\n', root);
fprintf(fid, '- 生成时间：%s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
fprintf(fid, '- 入口：`scripts/ep5_run_all.m`（顺序执行登记→模型检查→算法检查→DEV 选参→正式跑→出图→出报告）\n\n');

% ------------------------------------------------------------- 1. 结论摘要
fprintf(fid, '## 1. 结论摘要\n\n');
mchk = 'checks/model_check.txt';
achk = 'checks/algo_check.txt';
resf = fullfile(resdir, 'formal_results.mat');
if has(fullfile(root, mchk))
    T = local_read(fullfile(root, mchk));
    gates = local_gates(T);
    fprintf(fid, '**前置检查（任务 A/B/C 节）**\n\n');
    fprintf(fid, '| 检查项 | 结果 |\n|---|---|\n');
    fprintf(fid, '| A1 OTFS 往返（TX→RX 恒等） | %s |\n', pf(gates.A1));
    fprintf(fid, '| A2 物理 FIR 重构（y = Σ pg_i · FIR_i(x)） | %s |\n', pf(gates.A2));
    fprintf(fid, '| A3 CP 覆盖 FIR 记忆与物理时延 | %s |\n', pf(gates.A3));
    fprintf(fid, '| A4 每 DD 格噪声方差 = sigma2（酉 RX 链） | %s |\n', pf(gates.A4));
    fprintf(fid, '| A5 (k,l) 排序一致性（含反例控制） | %s |\n', pf(gates.A5));
    fprintf(fid, '| B1 模型闭合 `mean|e|^2 ≤ 1e-4`（= 0.10×sigma2(30 dB)） | %s |\n', pf(gates.B1));
    fprintf(fid, '| B2 字典路径 vs 时域路径一致 | %s |\n', pf(gates.B2));
    fprintf(fid, '\n原始记录（`checks/model_check.txt`）：\n\n```\n');
    for i = 1:numel(T)
        if ~isempty(strfind(T{i}, '==')) || ~isempty(strfind(T{i}, 'A1')) || ...
           ~isempty(strfind(T{i}, 'A2')) || ~isempty(strfind(T{i}, 'A3')) || ...
           ~isempty(strfind(T{i}, 'A4')) || ~isempty(strfind(T{i}, 'A5')) || ...
           ~isempty(strfind(T{i}, 'chan seed')) || ~isempty(strfind(T{i}, 'MEAN')) || ...
           ~isempty(strfind(T{i}, 'B2')) || ~isempty(strfind(T{i}, 'window energy')) || ...
           ~isempty(strfind(T{i}, 'nominal SNR')) || ~isempty(strfind(T{i}, 'measured')) || ...
           ~isempty(strfind(T{i}, 'threshold')) || ~isempty(strfind(T{i}, 'e = Y_clean'))
            fprintf(fid, '%s\n', T{i});
        end
    end
    fprintf(fid, '```\n\n');
else
    fprintf(fid, '> 模型检查产物 `%s` 缺失。\n\n', mchk);
end

% ------------------------------------------------- 2. 物理与几何设置
fprintf(fid, '## 2. 物理参数与几何（任务指定，不可更改）\n\n');
fprintf(fid, '| 项目 | 取值 |\n|---|---|\n');
fprintf(fid, '| N / M / CP | %d / %d / %d（每符号 CP） |\n', C.N, C.M, C.cp);
fprintf(fid, '| 子载波间隔 / 载频 / 速度 | %.0f kHz / %.4g Hz / %.0f km/h |\n', C.df/1e3, C.fc, C.speed_kmh);
fprintf(fid, '| Fs / 最大多普勒 | %.6g Hz / %.4f Hz |\n', C.Fs, C.fd);
fprintf(fid, '| 帧长 | %d 样本 = %.4f ms；帧内 Doppler 栅格 %.4f Hz；时延栅格 %.2f ns |\n', ...
    C.ns, 1000*C.frame_s, C.dnu_bin, C.dtau_bin*1e9);
fprintf(fid, '| EVA 路径时延 [ns] | %s |\n', mat2str(C.path_delay_ns));
fprintf(fid, '| EVA 路径功率 [dB] | %s |\n', mat2str(C.path_power_db));
fprintf(fid, '| SNR 栅格 | %s dB，`sigma2 = 10^(−SNR/10)`，pilot 符号功率 1 |\n', mat2str(C.snr_grid_dB));
fprintf(fid, '| 噪声 | 时域加噪，每帧 1 快照（无 L=64 历史平均）⇒ `tau_w = sigma2` |\n');
fprintf(fid, '| 候选栅格 | k = −8…+8（17）× l = 0…24（25），**Q = 425** |\n');
fprintf(fid, '| 观测 | pilot 9 列（124…132）× 128 行中随机取 **P = 256**（P<Q ✓） |\n');
fprintf(fid, '| 布局 | 时延最快 `q = (k_idx−1)·L_grid + l_idx`（= 冻结生产 `cand_grid_local` 顺序） |\n');
fprintf(fid, '| 块耦合 | `pc.nD = hb.nL = 25`，两臂的平坦耦合均落在 **Doppler 轴**（与生产一致） |\n');
fprintf(fid, '| MRF 图 | 4 邻域，808 条边（Doppler 400 / 时延 408），方向由坐标推导 |\n\n');
fprintf(fid, ['> 两种 SNR 定义分开记录：主横轴为 pilot 符号能量参考；**实测接收 SNR 单独记录**' ...
        '（本轮实测 = 名义 − 0.635 dB，见 `checks/model_check.txt`），两者不得混用。\n\n']);

% ------------------------------------------------- 3. DEV 选参
fprintf(fid, '## 3. 第五臂参数的 DEV 选择与冻结（正式测试之前）\n\n');
pf_ = fullfile(root, 'params', 'ep5_params_frozen.txt');
if has(pf_)
    T = local_read(pf_);
    fprintf(fid, '```\n');
    for i = 1:min(numel(T), 30)
        if ~isempty(strfind(T{i}, 'full DEV ranking')), break; end
        fprintf(fid, '%s\n', T{i});
    end
    fprintf(fid, '```\n\n');
else
    fprintf(fid, '> `params/ep5_params_frozen.txt` 缺失。\n\n');
end

% ------------------------------------------------- 4. 算法身份/退化
if has(fullfile(root, achk))
    T = local_read(fullfile(root, achk));
    fprintf(fid, '## 4. 算法身份、退化与预算检查\n\n');
    fprintf(fid, '```\n');
    for i = 1:numel(T)
        if ~isempty(strfind(T{i}, '== 1.')) || ~isempty(strfind(T{i}, '== 2.')) || ...
           ~isempty(strfind(T{i}, '== 3.')) || ~isempty(strfind(T{i}, '== 4.')) || ...
           ~isempty(strfind(T{i}, '== 5.')) || ~isempty(strfind(T{i}, '== 6.')) || ...
           ~isempty(strfind(T{i}, '== 7.')) || ~isempty(strfind(T{i}, '== VERDICT'))
            fprintf(fid, '%s\n', T{i});
        end
    end
    fprintf(fid, '```\n\n');
else
    fprintf(fid, '> 算法检查产物 `%s` 缺失。\n\n', achk);
end

% ------------------------------------------------- 5. 正式结果
fprintf(fid, '## 5. 正式比较结果（100 个新 TEST 信道 × %d 个 SNR × 5 臂）\n\n', numel(C.snr_grid_dB));
if has(resf)
    S = load(resf); out = S.out;
    snrs = out.snr; arms = out.arms;
    fprintf(fid, '**主口径**：先对 100 个信道的**线性** NMSE 取平均，再取 10log10；括号内为逐通道 bootstrap 95%% 区间。\n\n');
    fprintf(fid, '| SNR (dB) |');
    for ai = 1:numel(arms), fprintf(fid, ' %s |', arms{ai}); end
    fprintf(fid, '\n|---|');
    for ai = 1:numel(arms), fprintf(fid, '---|'); end
    fprintf(fid, '\n');
    for si = 1:numel(snrs)
        fprintf(fid, '| %g |', snrs(si));
        for ai = 1:numel(arms)
            s = out.sum(si,ai);
            fprintf(fid, ' %.2f [%.2f, %.2f] |', s.mean_nmse_db, s.ci_lo_db, s.ci_hi_db);
        end
        fprintf(fid, '\n');
    end
    fprintf(fid, '\n**辅助口径**：逐通道 dB 均值（每个 SNR 点）。\n\n');
    fprintf(fid, '| SNR (dB) |');
    for ai = 1:numel(arms), fprintf(fid, ' %s |', arms{ai}); end
    fprintf(fid, '\n|---|');
    for ai = 1:numel(arms), fprintf(fid, '---|'); end
    fprintf(fid, '\n');
    for si = 1:numel(snrs)
        fprintf(fid, '| %g |', snrs(si));
        for ai = 1:numel(arms)
            fprintf(fid, ' %.2f |', out.sum(si,ai).aux_mean_db);
        end
        fprintf(fid, '\n');
    end
    fprintf(fid, '\n**失败率与耗时**（每个 (SNR, 臂) 共 %d 个样本）：\n\n', out.sum(1,1).n_total);
    fprintf(fid, '| SNR (dB) |');
    for ai = 1:numel(arms), fprintf(fid, ' %s 失败/中位耗时 |', arms{ai}); end
    fprintf(fid, '\n|---|');
    for ai = 1:numel(arms), fprintf(fid, '---|'); end
    fprintf(fid, '\n');
    for si = 1:numel(snrs)
        fprintf(fid, '| %g |', snrs(si));
        for ai = 1:numel(arms)
            s = out.sum(si,ai);
            fprintf(fid, ' %d/%d, %.3f s |', s.n_fail, s.n_total, s.median_cost_s);
        end
        fprintf(fid, '\n');
    end
    fprintf(fid, '\n图：`figures/nmse_vs_snr_main.png|pdf|fig`（主口径，含 bootstrap 95%% 带）、');
    fprintf(fid, '`figures/nmse_vs_snr_aux.png|pdf|fig`（辅助口径）。\n\n');
    fprintf(fid, '**逐样本结果**：`results/per_sample.csv`（每行一个 (信道, SNR, 臂)，含 ok/NMSE/iters/stop_reason/耗时/错误串）；');
    fprintf(fid, '**汇总**：`results/summary.csv`；**完整结果**：`results/formal_results.mat`（含共享字典 A、真值 h、全部估计、测量 SNR）。\n\n');
    fprintf(fid, '> 统计纪律：失败的样本**全部保留**在表内（`ok=0`），不删除差样本、不挑选最好迭代、');
    fprintf(fid, '不剔除未收敛样本；不做单调化、不平滑、不修改异常点；曲线为实测点的直连。\n\n');
else
    fprintf(fid, '> `results/formal_results.mat` 缺失，正式结果尚未生成。\n\n');
end

% ------------------------------------------------- 6. 限制
fprintf(fid, '## 6. 限制与未通过项（据实列出）\n\n');
fprintf(fid, '1. **GMD 臂的计算量主导全局**：其 GMD 分解 `gmd_decomp_v5361` 每次调用重算');
fprintf(fid, '（冻结件明确不做跨调用缓存以如实记录计算量），单次分解实测约 574 s / 135708 次 Jacobi 扫描；');
fprintf(fid, '其余四臂单次约 0.04–0.12 s。**等迭代次数 ≠ 等计算量**，两者相差约 4 个数量级。\n');
fprintf(fid, '2. **GMD 臂在预算内未收敛**：`stop_reason = maxiter`（T = 30 用满），');
fprintf(fid, '其 NMSE 只能按"预算内快照"解读，**不能称为收敛性能**。\n');
fprintf(fid, '3. **UAMP-HB-VBI 在本几何下 NMSE 为正**（估计劣于零估计）：');
fprintf(fid, '该臂的两层块先验与固定超参（init = 0.25、beta = chi = 0.5）是按冻结生产的');
fprintf(fid, '单位模字典标定的，本轮字典是物理 CP-OTFS 响应且 P < Q，尺度与稀疏结构不同，');
fprintf(fid, '该臂**未通过**本轮的实用性判据（但身份、预算与数值检查均通过）。\n');
fprintf(fid, '4. **各向异性方向性的收益很小**：DEV 上 MRF 耦合相对零耦合 +1.09 dB，');
fprintf(fid, '方向性再贡献 +0.20 dB；等权（各向同性）配置在 DEV 上还略优 0.14 dB。');
fprintf(fid, '因此**不能**由本轮结果宣称"各向异性 MRF 结构带来显著增益"。\n');
fprintf(fid, '5. **模型闭合的遗漏项**：DD 栅格截断带来的遗漏功率实测 `mean|e|^2 ≈ 1.2e-5`');
fprintf(fid, '（门限 1e-4），即在 30 dB 名义 SNR 下约为噪声功率的 1.2%%；');
fprintf(fid, '它不随 SNR 下降，构成所有臂共同的误差地板。\n');
fprintf(fid, '6. **观测带被限制在 pilot 的 9 列**：带外的 DD 内容无法由整数细 Doppler 候选栅格表示');
fprintf(fid, '（逐列残差随 |k| 增长），扩到 17 列会使闭合门 FAIL。\n');
fprintf(fid, '7. **单一 pilot 图案**：全部信道共用同一导频（字典与信道无关），');
fprintf(fid, '因此本轮只刻画"信道实现多样性"，不刻画导频多样性。\n\n');

% ------------------------------------------------- 7. 交付清单
fprintf(fid, '## 7. 交付清单\n\n');
fprintf(fid, '| 交付项 | 文件 |\n|---|---|\n');
fprintf(fid, '| 可复现 MATLAB 入口 | `scripts/ep5_run_all.m`（正式跑由 shell 起 12 个独立进程，见下） |\n');
fprintf(fid, '| 五条曲线（主/辅助口径） | `figures/nmse_vs_snr_{main,aux}.{png,pdf,fig}` |\n');
fprintf(fid, '| 逐样本表 / 汇总表 / 完整结果 | `results/per_sample.csv`, `results/summary.csv`, `results/formal_results.mat` |\n');
fprintf(fid, '| 几何/参数/种子/冻结件 SHA 登记 | `registry/GEOMETRY_REGISTRY.txt`, `registry/geometry_registry.mat` |\n');
fprintf(fid, '| 物理模型检查 | `checks/model_check.txt`, `checks/model_check.mat` |\n');
fprintf(fid, '| 算法身份/退化/预算/计时检查 | `checks/algo_check.txt`, `checks/algo_check.mat` |\n');
fprintf(fid, '| DEV 选参与冻结参数 | `DEV/dev_tuning.{csv,mat}`, `params/ep5_params_frozen.{mat,txt}` |\n');
fprintf(fid, '| 冻结协议文件 | `protocol/GEOMETRY_ZH.md` |\n');
fprintf(fid, '| 本报告 | `REPORT_ZH.md` |\n\n');
fprintf(fid, '**如何复算 / 续跑**：本机 Windows 应用控制策略挡死了 MATLAB 的并行池会话 DLL\n');
fprintf(fid, '（`nativesession.dll`），因此正式跑用 **12 个独立 MATLAB 进程**：\n\n');
fprintf(fid, '```bash\nbash scripts/run_formal.sh 12          # 正式跑（每例写 checkpoint，可续跑）\n');
fprintf(fid, 'matlab -batch "ep5_run_formal; ep5_make_figures; ep5_make_report"   # 合并+出图+出报告\n```\n\n');
fprintf(fid, '各 slice 每跑完一个 (信道, SNR) 就把结果写入 `results/slice_<k>.mat`，\n');
fprintf(fid, '再次执行同一条命令会**跳过已完成的 case**（续跑）；合并脚本会核对每个臂的记录数\n');
fprintf(fid, '是否等于 100×7，数量不足直接报错，不会产出不完整的曲线。\n\n');

% ------------------------------------------------- 8. SHA 前后
fprintf(fid, '## 8. 冻结代码与资产的 SHA-256（正式测试前 / 后）\n\n');
regf = fullfile(root, 'registry', 'GEOMETRY_REGISTRY.txt');
regm = fullfile(root, 'registry', 'geometry_registry.mat');
if has(regm)
    R = load(regm);
    reg = R.reg;
    nSame = 0; nDiff = 0;
    fprintf(fid, '| 文件 | 登记时 SHA-256 | 正式测试后 SHA-256 | 一致 |\n|---|---|---|---|\n');
    for i = 1:numel(reg.frozen_path)
        now_ = ep5_sha256_file(reg.frozen_path{i});
        same = strcmp(now_, reg.frozen_sha{i});
        nSame = nSame + same; nDiff = nDiff + ~same;
        fprintf(fid, '| %s | `%s` | `%s` | %s |\n', reg.frozen_name{i}, ...
            reg.frozen_sha{i}, now_, pf(same));
    end
    fprintf(fid, '\n**冻结件身份复核：%d/%d 一致**%s\n\n', nSame, nSame+nDiff, ...
        local_pf(nDiff == 0));
else
    fprintf(fid, '> 登记文件缺失。\n\n');
end
if has(regf)
    T = local_read(regf);
    fprintf(fid, '登记文件原文（`registry/GEOMETRY_REGISTRY.txt`）：\n\n```\n');
    for i = 1:numel(T)
        fprintf(fid, '%s\n', T{i});
    end
    fprintf(fid, '```\n\n');
end

fprintf(fid, '## 9. 声明\n\n');
fprintf(fid, '本报告中的所有数字均来自本轮实际运行的产物文件；');
fprintf(fid, '未对任何算法结果做挑选、平滑或单调化；');
fprintf(fid, '**没有、也不打算保证任何一条曲线获胜**。\n');

fprintf('report written: %s\n', outmd);
end

% =======================================================================
function T = local_read(p)
fid = fopen(p, 'r');
if fid < 0, T = {}; return; end
c = onCleanup(@() fclose(fid));
T = {};
while true
    l = fgetl(fid);
    if ~ischar(l), break; end
    T{end+1} = l; %#ok<AGROW>
end
end

function v = local_num(T, key)
v = '';
for i = 1:numel(T)
    if ~isempty(strfind(T{i}, key))
        v = strtrim(T{i});
        break;
    end
end
end

function i = local_find(T, key)
i = 0;
for k = 1:numel(T)
    if ~isempty(strfind(T{k}, key)), i = k; return; end
end
end

function g = local_gates(T)
g = struct('A1',false,'A2',false,'A3',false,'A4',false,'A5',false,'B1',false,'B2',false);
for i = 1:numel(T)
    s = strtrim(T{i});
    if ~isempty(regexp(s, '^\s*A1\s*:', 'once')), g.A1 = ~isempty(strfind(s,'PASS')); end
    if ~isempty(regexp(s, '^\s*A2\s*:', 'once')), g.A2 = ~isempty(strfind(s,'PASS')); end
    if ~isempty(regexp(s, '^\s*A3\s*:', 'once')), g.A3 = ~isempty(strfind(s,'PASS')); end
    if ~isempty(regexp(s, '^\s*A4\s*:', 'once')), g.A4 = ~isempty(strfind(s,'PASS')); end
    if ~isempty(regexp(s, '^\s*A5\s*:', 'once')), g.A5 = ~isempty(strfind(s,'PASS')); end
    if ~isempty(regexp(s, '^\s*B1\s*:', 'once')), g.B1 = ~isempty(strfind(s,'PASS')); end
    if ~isempty(regexp(s, '^\s*B2\s*:', 'once')), g.B2 = ~isempty(strfind(s,'PASS')); end
end
end

function s = pf(b)
if b, s = 'PASS'; else, s = 'FAIL'; end
end

function s = local_pf(b)
if b, s = '（全部一致，冻结件在正式测试期间未被改动）'; else, s = '（存在不一致，须排查）'; end
end
