function C = expansion_config()
% EXPANSION_CONFIG  THE FROZEN PHYSICAL CONFIGURATION OF THIS ROUND.
%
% EVERY CASE IS DEFINED BY A SCENE LABEL, A CARRIER FREQUENCY, A SPEED,
% A DELAY SPREAD AND A GRID.  THE MAXIMUM DOPPLER IS **DERIVED**, NEVER
% TYPED IN:
%       fd = fc * (v_kmh/3.6) / 299792458
% NO CASE IS CHOSEN BY THE NUMBER OF DOPPLER ROWS IT WOULD PRODUCE.
%
% GROUP A - THE 2 GHz COMPATIBILITY BASELINE (fc = 2 GHz).
%   It exists so that the original TDL-C algorithm baseline can be compared
%   continuously.  IT IS NOT A STANDARD NTN CHANNEL AND NOT A MEASURED LEO
%   CHANNEL, AND THE SATELLITE COMMON DOPPLER IS NOT PART OF THE PATH
%   DOPPLER EXPANSION HERE.
%
% GROUP B - THE 28 GHz GROUND EXTENSION (fc = 28 GHz), UMa NLOS reference.
%   The two delay spreads are the 28 GHz UMa normal-delay (266 ns) and
%   long-delay (841 ns) entries of TR 38.901 V18.0.0 Table 7.7.3-2.
%   THEY ARE LINK-LEVEL PARAMETER COMBINATIONS OF A REFERENCE SCENARIO:
%   NOT A MEASURED CHANNEL AND NOT A FULL SPATIAL-CONSISTENCY UMa SIMULATION.
%
% THE MOTION IS HORIZONTAL, WITH A FIXED MOTION AZIMUTH OF 0 DEGREES.

C = struct();
C.c_light = 299792458;
C.df_hz = 15e3;                     % THE SUBCARRIER SPACING IS FIXED
C.phi_v_deg = 0;                     % THE MOTION AZIMUTH, FIXED
C.theta_v_deg = 90;                  % HORIZONTAL MOTION (AN IMPLEMENTATION CONVENTION)

% ---- GROUP A : the 2 GHz compatibility baseline --------------------------
% label, fc_Hz, v_kmh, DS_ns, note
grpA = { ...
 'A_2GHz_v500_DS300',  2e9, 500,  300, '2 GHz compatibility baseline, DS 300 ns (custom, not from Table 7.7.3-2)'; ...
 'A_2GHz_v500_DS1000', 2e9, 500, 1000, '2 GHz compatibility baseline, DS 1000 ns (custom, not from Table 7.7.3-2)'; ...
 'A_2GHz_v1200_DS300',  2e9, 1200, 300, '2 GHz compatibility baseline, DS 300 ns (custom, not from Table 7.7.3-2)'; ...
 'A_2GHz_v1200_DS1000',2e9, 1200, 1000,'2 GHz compatibility baseline, DS 1000 ns (custom, not from Table 7.7.3-2)'};

% ---- GROUP B : the 28 GHz ground extension, UMa NLOS reference ----------
grpB = { ...
 'B_28GHz_v50_DS266',  28e9,  50,  266, '28 GHz UMa NLOS reference, normal-delay profile (Table 7.7.3-2)'; ...
 'B_28GHz_v50_DS841',  28e9,  50,  841, '28 GHz UMa NLOS reference, long-delay profile (Table 7.7.3-2)'; ...
 'B_28GHz_v100_DS266', 28e9, 100,  266, '28 GHz UMa NLOS reference, normal-delay profile (Table 7.7.3-2)'; ...
 'B_28GHz_v100_DS841', 28e9, 100,  841, '28 GHz UMa NLOS reference, long-delay profile (Table 7.7.3-2)'; ...
 'B_28GHz_v200_DS266', 28e9, 200,  266, '28 GHz UMa NLOS reference, normal-delay profile (Table 7.7.3-2)'; ...
 'B_28GHz_v200_DS841', 28e9, 200,  841, '28 GHz UMa NLOS reference, long-delay profile (Table 7.7.3-2)'};

% ---- the grids ------------------------------------------------------------
% G0 the reference grid, G1 and G2 a finer Doppler resolution, G3 a finer
% delay resolution (a wider bandwidth).
grids = { ...
 'G0', 128,  64; ...
 'G1', 128, 128; ...
 'G2', 128, 256; ...
 'G3', 256, 128};

rows = {};
for j = 1:size(grpA,1)
    rows(end+1,:) = {grpA{j,1},'A_2GHz_compatibility_baseline',grpA{j,2},grpA{j,3},grpA{j,4}, ...
        grpA{j,2}*(grpA{j,3}/3.6)/C.c_light, grpA{j,5},'G0',128,64}; %#ok<AGROW>
end
for j = 1:size(grpB,1)
    rows(end+1,:) = {grpB{j,1},'B_28GHz_ground_UMa_NLOS_reference',grpB{j,2},grpB{j,3},grpB{j,4}, ...
        grpB{j,2}*(grpB{j,3}/3.6)/C.c_light, grpB{j,5},'G0',128,64}; %#ok<AGROW>
end
% ---- the grid experiment: the 1200 km/h case of group A and the 200 km/h
%      case of group B, on the three other grids ---------------------------
gridcases = {'A_2GHz_v1200_DS300','A_2GHz_v1200_DS1000', ...
             'B_28GHz_v200_DS266','B_28GHz_v200_DS841'};
for q = 1:numel(gridcases)
    base = rows(strcmp(rows(:,1),gridcases{q}),:);
    for g = 2:size(grids,1)
        rows(end+1,:) = {base{1},base{2},base{3},base{4},base{5},base{6},base{7}, ...
            grids{g,1},grids{g,2},grids{g,3}}; %#ok<AGROW>
    end
end

C.case_label = rows(:,1);
C.group      = rows(:,2);
C.fc_Hz      = cell2mat(rows(:,3));
C.v_kmh      = cell2mat(rows(:,4));
C.ds_ns      = cell2mat(rows(:,5));
C.fd_Hz      = cell2mat(rows(:,6));
C.source     = rows(:,7);
C.grid       = rows(:,8);
C.M          = cell2mat(rows(:,9));
C.N          = cell2mat(rows(:,10));
C.n_cases    = numel(C.case_label);

% ---- the group of a case, for the figures --------------------------------
C.groupA = strcmp(C.group,'A_2GHz_compatibility_baseline');
C.groupB = strcmp(C.group,'B_28GHz_ground_UMa_NLOS_reference');
end
