% identity_group: EST

function cases = ns_case_matrix(C)
%NS_CASE_MATRIX  The 40 physical conditions of this round.
%   cases = ns_case_matrix(C)
%
%   16 main cases   : seeds main_base+0..15, 300 km/h, DS/ASA/ZSA at the
%                      scenario medians, 50 deg elevation, NTN-CDL-B.
%   12 speed cases  : the FIRST 6 main seeds paired with 120 and 500 km/h.
%                      The SAME seed means the same initial phases, the
%                      same ray coupling and the same ray powers, so the
%                      difference is attributable to the velocity alone.
%   12 DS cases     : the FIRST 6 main seeds paired with the 10 % and
%                      90 % conditional quantiles of the scenario DS
%                      distribution. ASA and ZSA stay at the main point:
%                      this is a CONTROLLED-VARIABLE DS sensitivity, not a
%                      joint scenario draw.
%
%   cases is a struct array with fields: id, group, seed, v_ue_kmh,
%   ds_s, asa_deg, zsa_deg, elevation_deg, ds_source.

cases = struct('id',{},'group',{},'seed',{},'v_ue_kmh',{},'ds_s',{}, ...
                'asa_deg',{},'zoa_deg',{},'elevation_deg',{},'ds_source',{});

n = 0;
for i = 1:C.cases.n_main
    n = n + 1;
    cases(n) = mk_case(sprintf('MAIN%02d', i), 'MAIN', ...
        C.seeds.main_base + (i-1), C.mobility.v_ue_kmh_main, ...
        C.scenario.ds_target_s, C.scenario.asa_target_deg, C.scenario.zsa_target_deg, ...
        C.geometry.elevation_deg, 'scenario median (10^(-7.34) s)');
end

sp = C.mobility.v_ue_kmh_sensitivity;
for i = 1:6
    for j = 1:numel(sp)
        n = n + 1;
        cases(n) = mk_case(sprintf('SPEED%02d_%03d', i, sp(j)), 'SPEED', ...
            C.seeds.main_base + (i-1), sp(j), ...
            C.scenario.ds_target_s, C.scenario.asa_target_deg, C.scenario.zsa_target_deg, ...
            C.geometry.elevation_deg, 'scenario median (10^(-7.34) s)');
    end
end

for i = 1:6
    for j = 1:2
        if j == 1
            ds = C.scenario.ds_percentile_low;  lab = 'DS 10 % conditional quantile';
        else
            ds = C.scenario.ds_percentile_high; lab = 'DS 90 % conditional quantile';
        end
        n = n + 1;
        cases(n) = mk_case(sprintf('DS%02d_%d', i, j*10), 'DS', ...
            C.seeds.main_base + (i-1), C.mobility.v_ue_kmh_main, ...
            ds, C.scenario.asa_target_deg, C.scenario.zsa_target_deg, ...
            C.geometry.elevation_deg, lab);
    end
end

if n ~= C.cases.n_total
    error('NS:CASE:COUNT', 'Built %d cases, expected %d.', n, C.cases.n_total);
end
end

% =======================================================================
function c = mk_case(id, grp, seed, v, ds, asa, zsa, elev, dssrc)
c = struct('id',id,'group',grp,'seed',seed,'v_ue_kmh',v,'ds_s',ds, ...
           'asa_deg',asa,'zoa_deg',zsa,'elevation_deg',elev,'ds_source',dssrc);
end
