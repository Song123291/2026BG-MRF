function v = arm_identity_v2r1(what, arg)
% ARM_IDENTITY_V2R1 — 当前程序五臂身份的唯一来源（2026-10-09 GMD→GAMP 改版新增）。
%
% 为什么需要本文件：冻结协议资产 assets/protocol_v2.mat 的 pr.arms 记录的是
%   历史注册键 {'UAMP_GMDPRIOR', ...}，该资产为只读冻结件、不得改写。而本版
%   把臂 1 的推断引擎由共享 UAMP 似然改为 GMD 分解 + 双模块 GAMP，其算法键
%   必须随之改为 'GMD_GAMP_SBL'。二者通过本文件的【双向注册映射】连接：
%   协议键（冻结，不变） <-> 当前键（本版输出） <-> 显示名（图例） <-> 引擎。
%   任何使用协议键的地方（stats 选行）必须先经本文件映射回当前键；
%   任何产生结果行的地方（main）必须使用当前键。
%
% 用法：
%   arm_identity_v2r1('protocol_keys')          -> 1x5 cell（应与 pr.arms 相同）
%   arm_identity_v2r1('current_keys')            -> 1x5 cell（main/figs 使用）
%   arm_identity_v2r1('display_names')           -> 1x5 cell（fig 图例使用）
%   arm_identity_v2r1('engines')                 -> 1x5 cell（'GAMP'/'UAMP'）
%   arm_identity_v2r1('inner_budget_text')       -> 1x5 cell（各臂内外层预算登记）
%   arm_identity_v2r1('current_of_protocol', keys)-> 按协议键顺序映射为当前键
%   arm_identity_v2r1('protocol_of_current', keys)-> 反向映射
%   arm_identity_v2r1('index_current', key)      -> 当前键在 1..5 的下标
%
% 恒等不变量（由 r2_preflight P3 与本文件自检共同强制）：
%   - 五项；protocol_keys 与 pr.arms 逐项相等
%   - protocol_keys 与 current_keys 一一对应（除臂 1 外逐项相等）
%   - engines 恰有一个 'GAMP'（臂 1），其余四个 'UAMP'
%   - 显示名与引擎身份一致（GAMP 臂显示名必须含 'GAMP'）
if nargin < 1, error('U5G3:ARMID_ARG', 'what is required'); end

P = { 'UAMP_GMDPRIOR', 'BG_MRF', 'UAMP_PCPRIOR', 'UAMP_HBPRIOR', 'UAMP_NIGPRIOR' };
C = { 'GMD_GAMP_SBL',  'BG_MRF', 'UAMP_PCPRIOR', 'UAMP_HBPRIOR', 'UAMP_NIGPRIOR' };
D = { 'GMD-GAMP-SBL',   'BG+MRF', 'PC-SBL',       'HB-VBI',       'E-SBL' };
E = { 'GAMP',          'UAMP',   'UAMP',          'UAMP',         'UAMP' };
B = { 'outer<=30 (Tmax); inner TA=10,TB=10; GMD decomp separate', ...
      'outer<=30 (Tmax); inner BP maxit=30 tol=1e-6 damp=0.1', ...
      'outer<=30 (Tmax); inner none (single-sweep per outer)', ...
      'outer<=30 (Tmax); inner none (single-sweep per outer)', ...
      'outer<=30 (Tmax); inner none (single-sweep per outer)' };

assert(numel(P) == 5 && numel(C) == 5 && numel(D) == 5 && numel(E) == 5 && numel(B) == 5, ...
    'U5G3:ARMID_SHAPE', 'identity tables must all have 5 entries');
assert(numel(unique(P)) == 5 && numel(unique(C)) == 5 && numel(unique(D)) == 5, ...
    'U5G3:ARMID_DUP', 'identity keys must be unique');
assert(strcmp(E{1}, 'GAMP') && all(strcmp(E(2:5), 'UAMP')), ...
    'U5G3:ARMID_ENGINE', 'exactly arm 1 must be GAMP, arms 2-5 UAMP');
assert(~isempty(strfind(D{1}, 'GAMP')) && strcmp(C{1}, 'GMD_GAMP_SBL') && ...
    strcmp(P{1}, 'UAMP_GMDPRIOR'), 'U5G3:ARMID_ENGINE', ...
    'arm 1 must map UAMP_GMDPRIOR -> GMD_GAMP_SBL -> GMD-GAMP-SBL (GAMP engine)');
for i = 2:5
    assert(strcmp(P{i}, C{i}), 'U5G3:ARMID_UNCHANGED', ...
        'arms 2-5 keys must be unchanged from the frozen protocol (%s)', P{i});
end

switch what
    case 'protocol_keys',    v = P;
    case 'current_keys',     v = C;
    case 'display_names',    v = D;
    case 'engines',          v = E;
    case 'inner_budget_text',v = B;
    case 'changed_from_protocol'
        v = false(1, 5);
        for i = 1:5, v(i) = ~strcmp(P{i}, C{i}); end
    case 'current_of_protocol'
        arg = local_asrowcell(arg, 'current_of_protocol');
        v = cell(1, numel(arg));
        for i = 1:numel(arg)
            k = find(strcmp(P, arg{i}), 1);
            assert(~isempty(k), 'U5G3:ARMID_KEY', ...
                'input %s is not a registered protocol arm key', arg{i});
            v{i} = C{k};
        end
    case 'protocol_of_current'
        arg = local_asrowcell(arg, 'protocol_of_current');
        v = cell(1, numel(arg));
        for i = 1:numel(arg)
            k = find(strcmp(C, arg{i}), 1);
            assert(~isempty(k), 'U5G3:ARMID_KEY', ...
                'input %s is not a registered current arm key', arg{i});
            v{i} = P{k};
        end
    case 'index_current'
        k = find(strcmp(C, char(string(arg))), 1);
        assert(~isempty(k), 'U5G3:ARMID_KEY', ...
            'input %s is not a registered current arm key', char(string(arg)));
        v = k;
    otherwise
        error('U5G3:ARMID_ARG', 'unknown selector: %s', what);
end
end

function c = local_asrowcell(x, sel)
% Accept char / string / cellstr / categorical / string-array; return 1xN cell.
if ischar(x)
    c = cellstr(x);
elseif isstring(x)
    c = cellstr(x(:).');
elseif iscell(x)
    c = reshape(x, 1, []);
    for i = 1:numel(c)
        assert(ischar(c{i}) || isstring(c{i}), 'U5G3:ARMID_ARG', ...
            '%s: cell element %d is not text', sel, i);
        c{i} = char(string(c{i}));
    end
elseif iscategorical(x)
    c = cellstr(string(x));
else
    error('U5G3:ARMID_ARG', '%s: unsupported key type %s', sel, class(x));
end
assert(~isempty(c), 'U5G3:ARMID_ARG', '%s: empty key list', sel);
end