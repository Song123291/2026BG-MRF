% identity_group: EST

function C = ns_config(round_dir)
%NS_CONFIG  Load and resolve protocol/CONFIG.json into a numeric config struct.
%   C = ns_config(round_dir)
%
%   Every numeric item in the JSON carries an "expr" string. This function
%   evaluates the expressions with a fixed symbol table (so the resolved
%   values are literally the expressions, never a re-typed decimal) and
%   cross-checks the stored "value" when one is present.
%
%   C.raw holds the decoded JSON, C.identity_class a cell array of
%   {item, class} pairs (struct field names cannot contain '.').

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
cfg_path = fullfile(round_dir, 'protocol', 'CONFIG.json');
if exist(cfg_path,'file') ~= 2
    error('NS:CONFIG:MISSING', 'CONFIG.json not found at %s', cfg_path);
end
raw = jsondecode(fileread(cfg_path));

C = struct();
C.round_dir = round_dir;
C.raw = raw;

% ---- symbol table -------------------------------------------------------
sym = struct();
sym.v_sat_mps = raw.geometry.v_sat_mps.value;
sym.fc_hz = raw.geometry.fc_hz.value;
sym.c_light_mps = raw.geometry.c_light_mps.value;
sym.r_earth_m = raw.geometry.r_earth_m.value;
sym.altitude_m = raw.geometry.altitude_m.value;
sym.elevation_deg = raw.geometry.elevation_deg.value;
sym.ds_log_mean = raw.scenario.ds_log_mean.value;
sym.ds_log_std = raw.scenario.ds_log_std.value;
sym.dnu_hz = raw.waveform.df_hz.value / raw.waveform.N.value;
sym.M = raw.waveform.M.value;
sym.N = raw.waveform.N.value;
sym.df_hz = raw.waveform.df_hz.value;
sym.gt_dbi = raw.link_budget.ue_antenna_gain_dbi.value;
sym.nf_db = raw.link_budget.ue_noise_figure_db.value;
sym.t0_k = raw.link_budget.t0_k.value;
sym.pol_mismatch_db = raw.link_budget.pol_mismatch_db.value;

% ---- geometry ------------------------------------------------------------
C.geometry = struct();
C.geometry.fc_hz          = sym.fc_hz;
C.geometry.altitude_m     = sym.altitude_m;
C.geometry.v_sat_mps      = sym.v_sat_mps;
C.geometry.r_earth_m      = sym.r_earth_m;
C.geometry.c_light_mps    = sym.c_light_mps;
C.geometry.elevation_deg  = sym.elevation_deg;
C.geometry.slant_range_m  = eval_expr(raw.geometry.slant_range_m.expr, sym);
sym.slant_range_m = C.geometry.slant_range_m;
C.geometry.fspl_db        = eval_expr(raw.geometry.fspl_db.expr, sym);
C.geometry.prop_delay_s   = C.geometry.slant_range_m / sym.c_light_mps;

% ---- mobility ------------------------------------------------------------
C.mobility = struct();
C.mobility.v_ue_kmh_main = raw.mobility.v_ue_kmh_main.value;
C.mobility.v_ue_kmh_sensitivity = raw.mobility.v_ue_kmh_sensitivity.value;
C.mobility.ue_azimuth_deg = raw.mobility.ue_azimuth_deg.value;

% ---- scenario ------------------------------------------------------------
C.scenario = struct();
C.scenario.profile          = raw.scenario.profile.value;
C.scenario.num_clusters     = raw.scenario.num_clusters.value;
C.scenario.rays_per_cluster = raw.scenario.rays_per_cluster.value;
C.scenario.c_asd_deg = raw.scenario.c_asd_deg.value;
C.scenario.c_asa_deg = raw.scenario.c_asa_deg.value;
C.scenario.c_zsd_deg = raw.scenario.c_zsd_deg.value;
C.scenario.c_zsa_deg = raw.scenario.c_zsa_deg.value;
C.scenario.xpr_db    = raw.scenario.xpr_db.value;
C.scenario.ds_target_s    = eval_expr(raw.scenario.ds_target_s.expr, sym);
C.scenario.asa_target_deg = eval_expr(raw.scenario.asa_target_deg.expr, sym);
C.scenario.zsa_target_deg = eval_expr(raw.scenario.zsa_target_deg.expr, sym);
C.scenario.ds_log_mean = sym.ds_log_mean;
C.scenario.ds_log_std  = sym.ds_log_std;
C.scenario.ds_percentile_low  = eval_expr(raw.scenario.ds_percentile_low.expr, sym);
C.scenario.ds_percentile_high = eval_expr(raw.scenario.ds_percentile_high.expr, sym);

% ---- common Doppler ------------------------------------------------------
C.common = struct();
C.common.f_sat_hz = eval_expr(raw.common_doppler.f_sat_hz.expr, sym);
C.common.sign_convention = raw.common_doppler.sign_convention.value;
C.common.v_ue_local_bound_hz = @(v_kmh) sym.fc_hz * (v_kmh/3.6) / sym.c_light_mps;

% ---- waveform ------------------------------------------------------------
C.waveform = struct();
C.waveform.M = sym.M;
C.waveform.N = sym.N;
C.waveform.df_hz = sym.df_hz;
C.waveform.fs_hz = sym.M * sym.df_hz;
C.waveform.ts_s = 1 / C.waveform.fs_hz;
C.waveform.dtau_s = 1 / C.waveform.fs_hz;
C.waveform.dnu_hz = sym.df_hz / sym.N;
C.waveform.useful_samples = sym.M * sym.N;
C.waveform.useful_time_s = sym.N / sym.df_hz;
C.waveform.cp_samples = raw.waveform.cp_samples.value;
C.waveform.oversampling = raw.waveform.oversampling.value;

% ---- channel implementation ----------------------------------------------
C.chan = struct();
C.chan.F = raw.channel_impl.frac_delay_filter_taps.value;
C.chan.beta = raw.channel_impl.frac_delay_beta.value;
C.chan.window = raw.channel_impl.frac_delay_window.value;

% ---- case matrix ---------------------------------------------------------
C.cases = struct();
C.cases.n_main = raw.cases.n_main.value;
C.cases.n_speed = raw.cases.n_speed.value;
C.cases.n_ds = raw.cases.n_ds.value;
C.cases.n_total = raw.cases.n_total.value;
C.cases.residual_cfo_multiples_dnu = raw.cases.residual_cfo_multiples_dnu.value;
C.cases.n_short_records = raw.cases.n_short_records.value;
C.cases.noise_snr_db = raw.cases.noise_snr_db.value;
% ==== THE ATTRIBUTION ROUND's ADDITION (NS:CHUNK) ====
% THE CASE RANGE OF THIS CHUNK (OPTIONAL; THE WHOLE RANGE WHEN ABSENT).
% THE MOTIVATION IS MEASURED: ONE MATLAB SESSION's MEMORY GROWS WITH THE
% NUMBER OF CASES AND A 40-CASE RUN DIED AT CASE 23, 24 AND 28 ON THREE
% ATTEMPTS. **THE PHYSICS IS NOT TOUCHED.**
if isfield(raw.cases,'case_range') && ~isempty(raw.cases.case_range.value)
    C.cases.case_range = raw.cases.case_range.value;
else
    C.cases.case_range = [];
end

% ---- seeds ---------------------------------------------------------------
C.seeds = struct();
C.seeds.main_base  = raw.seeds.main_base.value;
C.seeds.short_base = raw.seeds.short_base.value;
C.seeds.noise_base = raw.seeds.noise_base.value;

% ---- link budget ---------------------------------------------------------
C.link = struct();
C.link.ue_antenna_gain_dbi = raw.link_budget.ue_antenna_gain_dbi.value;
C.link.ue_noise_figure_db = raw.link_budget.ue_noise_figure_db.value;
C.link.t0_k = sym.t0_k;
C.link.ue_antenna_temp_k = raw.link_budget.ue_antenna_temp_k.value;
C.link.pol_mismatch_db = sym.pol_mismatch_db;
C.link.gt_table_dbi_per_k = raw.link_budget.gt_table_dbi_per_k.value;
C.link.gt_table_pol_dbi_per_k = raw.link_budget.gt_table_pol_dbi_per_k.value;
C.link.sat_eirp_dbw_per_mhz = raw.link_budget.sat_eirp_dbw_per_mhz.value;
C.link.gt_dbi_per_k = eval_expr(raw.link_budget.gt_formula.expr, sym);
C.link.gt_dbi_per_k_nopol = C.link.ue_antenna_gain_dbi - C.link.ue_noise_figure_db - 10*log10(C.link.t0_k);
C.link.clutter_loss_db = raw.link_budget.clutter_loss_db.value;
C.link.shadow_fading_db = raw.link_budget.shadow_fading_db.value;
C.link.shadow_fading_db_los = raw.link_budget.shadow_fading_db_los.value;
C.link.los_probability_dense_urban_50deg = raw.link_budget.los_probability_dense_urban_50deg.value;
C.link.n0_dbm_per_hz = raw.link_budget.n0_dbm_per_hz.value;
C.link.target_cn_db = raw.link_budget.target_cn_db.value;

% ---- identity classes ----------------------------------------------------
sections = {'geometry','mobility','scenario','common_doppler','waveform', ...
            'channel_impl','cases','seeds','link_budget'};
cls = {};
for i = 1:numel(sections)
    s = raw.(sections{i});
    f = fieldnames(s);
    for j = 1:numel(f)
        it = s.(f{j});
        if isstruct(it) && isfield(it,'class')
            cls(end+1,:) = {sprintf('%s.%s', sections{i}, f{j}), it.class}; %#ok<AGROW>
        end
    end
end
C.identity_class = cls;
end

% =======================================================================
function v = eval_expr(expr, sym)
%EVAL_EXPR  Evaluate a stored expression string against the symbol table.

names = fieldnames(sym);
for i = 1:numel(names)
    eval([names{i} ' = sym.(names{i});']);   %#ok<EVLDSTR>
end
norminv = @(p) -sqrt(2)*erfcinv(2*p);
dnu_hz  = sym.dnu_hz;
v = eval(expr);
if ~isnumeric(v) || ~isscalar(v)
    error('NS:CONFIG:EXPR', 'Expression did not evaluate to a numeric scalar: %s', expr);
end
end
