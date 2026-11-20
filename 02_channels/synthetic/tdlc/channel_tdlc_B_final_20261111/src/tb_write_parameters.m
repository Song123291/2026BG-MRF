function tb_write_parameters(C)
% TB_WRITE_PARAMETERS  THE PARAMETER TABLE OF THE B ROUND.
%
% IDENTITY: channel_tdlc_B_final_20261111
%
% EVERY ROW CARRIES: the parameter, its value, its unit, its source and HOW
% IT DIFFERS FROM THE BASELINE THAT THIS ROUND INHERITS.

f = fullfile(C.root,'parameters.csv');
fid = fopen(f,'w');
fprintf(fid,'parameter,value,unit,source,difference_from_the_baseline\n');
w = @(p,v,u,s,d) fprintf(fid,'%s,"%s",%s,"%s","%s"\n',p,v,u,s,d);
w('N','64','-','the task (the OTFS Doppler bins)','unchanged');
w('M','128','-','the task (the OTFS delay cells)','unchanged');
w('df','15000','Hz','the task (the subcarrier spacing)','unchanged');
w('dtau','520.833333333','ns','1/(M*df)','unchanged');
w('dnu','234.375','Hz','df/N','unchanged');
w('profile','TDL-C','-','TR 38.901 V18.0.0 Table 7.7.2-3','unchanged (the TDL-C PDP is kept)');
w('DS','1000','ns','the baseline (run_comparison.m candidate 5, checks.txt DS_original_ns=999.995822139)','unchanged; it is NOT changed to fill the empty columns');
w('fd','1875','Hz','the baseline (checks.txt fd_hz=1875 = 8*dnu)','unchanged; it is the inherited Doppler SCALE, used as a statistical extension benchmark');
w('fd_per_dnu','8','-','fd/dnu','unchanged');
w('carrier_frequency','not used','-','-','the baseline illustrated fd=1875 Hz with fc=4 GHz / 506 km/h; this round INVENTS NO fc AND BACK-SOLVES NO VELOCITY: the angle projection uses |v|/lambda = fd');
w('velocity_direction','theta_v = 90 deg, phi_v = 0 deg','deg','the ground UE convention (horizontal motion) and the azimuth fixed by the earlier round','newly declared; it is an IMPLEMENTATION CONVENTION, not a measured parameter');
w('cluster_angles','CDL-C Table 7.7.1-3','-','the AOA and the ZOA of each of the 24 clusters','NEW: the baseline had no angles at all');
w('cASA','15','deg','TR 38.901 V18.0.0 Table 7.7.1-3','NEW');
w('cZSA','7','deg','TR 38.901 V18.0.0 Table 7.7.1-3','NEW');
w('ray_offsets','Table 7.5-3','deg','the 10 offset magnitudes, each used with both signs','NEW');
w('rays_per_cluster','20','-','TR 38.901 V18.0.0 clause 7.7.1','NEW: the baseline had one complex Gaussian per occupied cell');
w('intra_cluster_coupling','random permutation of the 20 signed offsets','-','clause 7.7.1 Step 2','NEW');
w('doppler_formula','nu = fd * (r^rx . v_hat)','-','clause 7.5 equation (7.5-25) with |v|/lambda = fd','NEW: the baseline used one common on-grid Jakes spectrum in every delay column');
w('ray_power','P_n/20','-','clause 7.5 equation (7.5-22)','NEW');
w('initial_phase','U(-pi,pi)','rad','clause 7.5 Step 10','NEW');
w('delay_scaling','tau_n = tau_norm_n * DS','ns','clause 7.7.3 equation (7.7-1)','unchanged');
w('delay_quantisation','l = round(tau/dtau)','-','the grid','unchanged');
w('doppler_quantisation','k = round(nu/dnu)','-','the grid','NEW as a per-ray quantity; the baseline had the same integer grid');
w('fractional_leakage','none','-','-','unchanged (none in the baseline either)');
w('background_or_diffuse','none','-','-','unchanged');
w('realisation_normalisation','none','-','the task','CHANGED: the baseline normalised every realisation to unit energy; the raw complex channel is delivered here');
w('expected_power_normalisation','sum(P_n) = 1 over the 24 taps','-','the task','unchanged');
w('seed_angle_pair','2026111101','-','the task','NEW (the baseline seed was 621000001 and drove a Jakes draw)');
w('seed_phase','2026111102','-','the task','NEW');
w('baseline_seed','621000001','-','run_comparison.m','the seed of the baseline figure, recorded for the comparison only');
w('baseline_expected_nonzeros','221','-','the baseline checks.txt','for the comparison only');
w('angle_handling_azimuth','wrapped into [-180,180)','deg','clause 7.7.5.1 note','NEW');
w('angle_handling_zenith','wrapped into [0,360], reflected as 360-theta when in [180,360]','deg','clause 7.5 after equation (7.5-18)','NEW');
w('cluster_delay_model','no sub-cluster delay spread','-','clause 7.7.1 Step 4 (a weaker cluster)','NEW');
fclose(fid);
end
