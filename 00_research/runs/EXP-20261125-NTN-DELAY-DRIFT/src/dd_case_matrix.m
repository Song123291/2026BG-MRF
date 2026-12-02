% identity_group: ORCH

function cases = dd_case_matrix(C)
%DD_CASE_MATRIX  The case matrix of the round.
%   cases = dd_case_matrix(C)
%
%   GROUPS (each group is a CONTROLLED-VARIABLE sweep; the PRIMARY group
%   is the design point and everything else varies ONE thing):
%
%     PRIMARY      the current physical configuration, noise free, the
%                  whole frame observed, the upstream's drift sign, the
%                  frame-start reference. INDEPENDENT CONFIRMATION
%                  channels with FRESH seeds (12 of them).
%     OBS_SWEEP    the receiver observes a fraction of the frame. The
%                  frame structure (M, N, df) is UNCHANGED, so the delay
%                  and Doppler grid resolutions are not coupled to it.
%     BW_SWEEP     the bandwidth is swept through M (B = M*df). This also
%                  changes the delay-grid cell, so the drift measured in
%                  CELLS changes with it.
%     SIGN_SWEEP   the sign of the delay rate (approaching / receding).
%     REFTIME      the reference instant: the frame start or the frame
%                  centre.
%     NOISE        the noise conditions of the upstream round (0, 10,
%                  20 dB) on the design point.
%     DS_SWEEP     the DS sensitivity points of the upstream round.
%     DEV          the UPSTREAM round's own channels, used for the
%                  development probes and the tolerance determination
%                  ONLY. They are NOT part of the confirmation.
%
%   The number of channels per sweep group is nsub; the PRIMARY group
%   always uses the full confirmation set.
%
%   cases is a struct array with the fields: id, group, seed, v_ue_kmh,
%   ds_s, asa_deg, zoa_deg, M, obs_fraction, ref_time, tau_dot_sign,
%   snr_db.

cases = struct('id',{},'group',{},'seed',{},'v_ue_kmh',{},'ds_s',{}, ...
               'asa_deg',{},'zoa_deg',{},'M',{},'obs_fraction',{}, ...
               'ref_time',{},'tau_dot_sign',{},'snr_db',{});

v   = C.up.mobility.v_ue_kmh_main;
ds  = C.up.scenario.ds_target_s;
asa = C.up.scenario.asa_target_deg;
zoa = C.up.scenario.zsa_target_deg;
M0  = C.waveform.M;
dslo = C.up.scenario.ds_percentile_low;
dshi = C.up.scenario.ds_percentile_high;

nconf = C.seeds.confirm_channel_count;
ndev  = C.seeds.dev_channel_count;
nsub  = min(4, nconf);
seed_conf = C.seeds.confirm_channel_base;
seed_dev  = C.seeds.dev_channel_base;

% ---- PRIMARY -----------------------------------------------------------
for i = 1:nconf
    cases = [cases, mk_case(sprintf('PRIM%02d', i), 'PRIMARY', seed_conf+i-1, ...
        v, ds, asa, zoa, M0, 1.0, 'frame_start', +1, NaN)]; %#ok<AGROW>
end

% ---- OBS_SWEEP ---------------------------------------------------------
for i = 1:nsub
    for fo = [0.125, 0.25, 0.5]
        cases = [cases, mk_case(sprintf('OBS%02d_%03d', i, round(fo*1000)), ...
            'OBS_SWEEP', seed_conf+i-1, v, ds, asa, zoa, M0, fo, ...
            'frame_start', +1, NaN)]; %#ok<AGROW>
    end
end

% ---- BW_SWEEP ----------------------------------------------------------
for i = 1:nsub
    for Mb = [128, 256, 512]
        cases = [cases, mk_case(sprintf('BW%02d_M%04d', i, Mb), 'BW_SWEEP', ...
            seed_conf+i-1, v, ds, asa, zoa, Mb, 1.0, 'frame_start', +1, NaN)]; %#ok<AGROW>
    end
end

% ---- SIGN_SWEEP --------------------------------------------------------
for i = 1:nsub
    cases = [cases, mk_case(sprintf('SIGN%02d_NEG', i), 'SIGN_SWEEP', ...
        seed_conf+i-1, v, ds, asa, zoa, M0, 1.0, 'frame_start', -1, NaN)]; %#ok<AGROW>
end

% ---- REFTIME -----------------------------------------------------------
for i = 1:nsub
    cases = [cases, mk_case(sprintf('REF%02d_CENTRE', i), 'REFTIME', ...
        seed_conf+i-1, v, ds, asa, zoa, M0, 1.0, 'frame_centre', +1, NaN)]; %#ok<AGROW>
end

% ---- NOISE -------------------------------------------------------------
for i = 1:nsub
    for snr = [0, 10, 20]
        cases = [cases, mk_case(sprintf('NOISE%02d_S%02d', i, snr), 'NOISE', ...
            seed_conf+i-1, v, ds, asa, zoa, M0, 1.0, 'frame_start', +1, snr)]; %#ok<AGROW>
    end
end

% ---- DEV (the upstream round's own channels; development only) --------
for i = 1:ndev
    cases = [cases, mk_case(sprintf('DEV%02d', i), 'DEV', seed_dev+i-1, ...
        v, ds, asa, zoa, M0, 1.0, 'frame_start', +1, NaN)]; %#ok<AGROW>
end

% ---- the DS sensitivity of the upstream round, on the confirmation set --
for i = 1:nsub
    cases = [cases, mk_case(sprintf('DS%02d_LO', i), 'DS_SWEEP', seed_conf+i-1, ...
        v, dslo, asa, zoa, M0, 1.0, 'frame_start', +1, NaN)]; %#ok<AGROW>
    cases = [cases, mk_case(sprintf('DS%02d_HI', i), 'DS_SWEEP', seed_conf+i-1, ...
        v, dshi, asa, zoa, M0, 1.0, 'frame_start', +1, NaN)]; %#ok<AGROW>
end
end

% =======================================================================
function c = mk_case(id, grp, seed, v, ds, asa, zoa, M, fo, ref, sg, snr)
c = struct('id',id,'group',grp,'seed',seed,'v_ue_kmh',v,'ds_s',ds, ...
           'asa_deg',asa,'zoa_deg',zoa,'M',M,'obs_fraction',fo, ...
           'ref_time',ref,'tau_dot_sign',sg,'snr_db',snr);
end
