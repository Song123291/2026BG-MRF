% identity_group: STAT

function dd_make_parameters(round_dir)
%DD_MAKE_PARAMETERS  Write the round's parameter table (parameters.csv).
%   dd_make_parameters(round_dir)
%
%   The table has the three columns item, value, source. The source must
%   say WHERE the number comes from: this round, a standard clause, or a
%   file:line. Every number is READ FROM the resolved configuration, so
%   the table cannot drift away from the code.

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));
C = dd_config(round_dir);

r = {};
put = @(item, value, source) 0; %#ok<NASGU>
r = [r; {'carrier_fc_hz', C.geom.fc_hz, 'standard: TR 38.811 V15.4.0 Sec.5.1 Table 5.1-1 (p24)'}];
r = [r; {'altitude_m', C.geom.altitude_m, 'standard: TR 38.811 Sec.5.1 Table 5.1-1 (p24), D3 reference point'}];
r = [r; {'v_sat_mps', C.geom.v_sat_mps, 'standard: TR 38.811 Sec.5.3.4.3 (p35), 600 km orbital speed'}];
r = [r; {'elevation_deg', C.geom.elevation_deg, 'standard: TR 38.811 Sec.6.7.2 Table 6.7.2-4a (p71)'}];
r = [r; {'slant_range_m', C.geom.slant_range_m, 'standard: TR 38.811 Sec.6.6.2 eq. (6.6-3) (p48)'}];
r = [r; {'f_sat_hz', C.geom.f_sat_hz, 'standard: TR 38.811 Sec.5.3.4.3 (p34-35)'}];
r = [r; {'tau_dot_common_s_per_s', C.tau_dot_common_s, 'this round: -f_sat/fc, the sign convention nu = -fc*tau_dot'}];
r = [r; {'delta_tau_in_frame_s', C.delta_tau_in_frame_s, 'this round: tau_dot_common * T_obs'}];
r = [r; {'eta_delay_cells', C.eta_delay_cells, 'this round: |tau_dot| T_obs / dtau'}];
r = [r; {'doppler_squint_hz', C.squint_hz, 'this round: B * tau_dot_common'}];
r = [r; {'eta_doppler_cells', C.eta_doppler_cells, 'this round: |B tau_dot| / dnu'}];
r = [r; {'dse_significance_paper_metric', C.dse_significance, 'standard: arXiv:2310.07200 Sec.III.2, (N+2)M|tau_dot|'}];
r = [r; {'eta_delay_cells_ray_max', C.prim.eta_ray_max, 'this round: the bound |v_ue|/c (far-field first order)'}];
r = [r; {'M_subcarriers', C.waveform.M, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'N_doppler_bins', C.waveform.N, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'df_hz', C.waveform.df_hz, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'fs_hz', C.prim.fs_hz, 'this round: M*df'}];
r = [r; {'ts_s', C.prim.ts_s, 'this round: 1/fs'}];
r = [r; {'dtau_s', C.prim.dtau_s, 'this round: 1/fs'}];
r = [r; {'dnu_hz', C.prim.dnu_hz, 'this round: df/N'}];
r = [r; {'cp_samples', C.waveform.cp_samples, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'frac_delay_filter_taps', C.interp.F, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'frac_delay_beta', C.interp.beta, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'frac_delay_calibration', 'off', 'this round: the propagator does not calibrate (see the config note)'}];
r = [r; {'guard_samples', C.guard_samples, 'this round: the boundary guard (the config)'}];
r = [r; {'v_ue_kmh_main', C.up.mobility.v_ue_kmh_main, 'this round: the upstream frozen configuration (system_design)'}];
r = [r; {'ds_target_s', C.up.scenario.ds_target_s, 'standard: TR 38.811 Table 6.7.2-4a (p71), log-median'}];
r = [r; {'seed_dev_base', C.seeds.dev_channel_base, 'this round: the upstream own channels (development only)'}];
r = [r; {'seed_confirm_base', C.seeds.confirm_channel_base, 'this round: fresh prefix (the independent confirmation)'}];
r = [r; {'seed_confirm_noise_base', C.seeds.confirm_noise_base, 'this round: fresh prefix (the noise stream)'}];
r = [r; {'fit_delta_c_range_samples', sprintf('[%g, %g]', C.fit.delta_c_samples_range(1), C.fit.delta_c_samples_range(2)), 'this round: the fit grid (the config)'}];
r = [r; {'fit_delta_c_coarse_step_samples', C.fit.delta_c_samples_coarse_step, 'this round: the fit grid (the config)'}];
r = [r; {'fit_delta_c_fine_step_samples', C.fit.delta_c_samples_fine_step, 'this round: the fit grid (the config)'}];
r = [r; {'fit_delta_nu_range_hz', sprintf('[%g, %g]', C.fit.delta_nu_hz_range(1), C.fit.delta_nu_hz_range(2)), 'this round: the fit grid (the config)'}];
r = [r; {'fit_delta_nu_coarse_step_hz', C.fit.delta_nu_hz_coarse_step, 'this round: the fit grid (the config)'}];
r = [r; {'fit_delta_nu_fine_step_hz', C.fit.delta_nu_hz_fine_step, 'this round: the fit grid (the config)'}];
r = [r; {'fit_train_fraction', C.fit.train_fraction, 'this round: the training window of model B_train (the config)'}];
r = [r; {'bootstrap_replicates', 9999, 'this round: the paired percentile bootstrap (the tables tool)'}];
r = [r; {'bootstrap_seed', 20261126, 'this round: the paired percentile bootstrap (the tables tool)'}];
r = [r; {'max_num_comp_threads', C.max_num_comp_threads, 'this round: pinned (the upstream identity requirement)'}];
r = [r; {'compensation_operators', 'O0, O1, O2', 'this round: the model contract Sec.5.3'}];
r = [r; {'compensation_domains', 'channel, signal', 'this round: the model contract Sec.6.4'}];
r = [r; {'models', 'A, B_train, B_oracle, C', 'this round: the model contract Sec.6.1'}];
r = [r; {'sign_convention', 'nu = -fc * tau_dot', 'this round: the model contract Sec.1.3; confirmed by arXiv:2302.06156 eq.(4)-(5) and arXiv:2310.07200 eq.(5)-(6)'}];
r = [r; {'delay_trajectory', 'tau_p(t) = tau_p(0) + tau_dot_p * t', 'this round: the model contract Sec.3.1; equals arXiv:2302.06156 eq.(4)-(5)'}];
r = [r; {'reference_time', 'frame_start (t0 = the first CP sample)', 'this round: the model contract Sec.1.1'}];

hdr = {'item','value','source'};
dd_write_csv(fullfile(round_dir, 'parameters.csv'), hdr, r);
fprintf('parameters: %d rows\n', size(r,1));
end
