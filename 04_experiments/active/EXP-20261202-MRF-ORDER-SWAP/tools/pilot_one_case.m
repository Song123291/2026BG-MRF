% A ONE-CASE PILOT: THE G1 REFERENCE CHECK, ON ONE (CHANNEL, SNR).
C = p0_config();
Cf = fa_config(); G = tud_grid(tud_config());
MS_REG = struct('linemode','registered','policy_tag','skip_all','bp',struct(), ...
    'grad_probe',[],'growth',1,'step0',[],'scan_grid',[],'scan_refine',0, ...
    'scan_rho',3,'step_cap',[]);
MS_FIX = mcl_config().mstep_opts;
ci = 111; sn = 15;
K = p0_load_case(C,ci,sn);
fprintf('the observation SHA: %s\n', K.sha);
base = struct('learn',true,'h_damp',0,'g_damp',0,'rho_damp',0,'v_damp',0, ...
  'vh_mode','damped','T',30,'stop_on_stable',false,'keep_h_traj',true, ...
  'final_residual_check',true,'stage_order','v_first');
for k = 1:2
  if k==1, cfg = base; cfg.mstep = MS_REG; nm = 'V4_registered(BASE)';
  else, cfg = base; cfg.mstep = MS_FIX; nm = 'V0_scan1d_default(MSTEP_FIX)'; end
  B = load(K.file,'obs');
  t0 = tic; o = mcl_arm(B.obs,cfg); w = toc(t0);
  h30 = o.h_traj{30};
  n30 = fa_nmse(Cf,G,h30,K.truth.H);
  fprintf('%-34s nmse30=%.17g  it=%d nbp=%d nm=%d wall=%.2fs branch=%s\n', ...
    nm, n30, o.iters, o.n_bp, o.n_mstep, w, o.traj.stage_order_used{1});
end
% THE DELIVERED REFERENCE ROWS FOR THIS CASE.
D = p0_delivered_refs(C);
for i = 1:numel(D.ci)
  if D.ci{i}==ci && D.snr{i}==sn
    fprintf('the DELIVERED %-10s nmse30=%.17g\n', D.arm{i}, D.nmse{i});
  end
end
