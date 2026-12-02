function cfo_write_diag(fn, rows)
%CFO_WRITE_DIAG -- WRITE ONE SLOT's EXTRA COLUMNS (QUOTE-AWARE CSV).
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THIS FILE HOLDS THE PER-SLOT QUANTITIES THAT THE PARENT's 27-COLUMN
% RESULT ROW DOES NOT CARRY:
%
%   the_nmse_linear_displaced / the_nmse_dB_displaced
%       THE SAME ESTIMATE SCORED AGAINST THE **RECEIVER-FRAME CHANNEL**
%       (THE DISPLACED MAP). IT IS THE DIAGNOSTIC THAT SEPARATES THE TWO
%       EFFECTS: THE GRID-MISALIGNMENT PENALTY (THE HEADLINE NMSE) AND THE
%       ESTIMATOR's OWN ACCURACY UNDER THE RESIDUAL (THIS COLUMN).
%   the_n_moved / the_energy_moved_frac
%       HOW MANY RAYS CHANGED THEIR DOPPLER BIN AND WHAT SHARE OF THE
%       PATH ENERGY THEY CARRY.
%   the_floor_ideal_linear / the_floor_displaced_linear / the_predicted_increment_dB
%       THE NMSE A **PERFECT** ESTIMATOR OF THE RESPECTIVE MAP WOULD OBTAIN
%       AGAINST THE CHANNEL OF RECORD, AND THEIR RATIO IN dB. THE
%       PREDICTED INCREMENT IS THE GRID-MISALIGNMENT FLOOR.
%   the_noise_sha256 / the_y_sha256
%       THE HASHES OF THE NOISE VECTOR AND OF THE OBSERVATION. THE NOISE
%       HASH IS THE PROOF OF THE COMMON-RANDOM-NUMBERS PROPERTY: IT IS
%       IDENTICAL IN EVERY CONDITION.
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'CFO:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
hdr = {'the_case_id','the_snr_dB','the_condition','the_df_hz', ...
    'the_algorithm_id','the_arm', ...
    'the_nmse_linear_displaced','the_nmse_dB_displaced', ...
    'the_n_ray','the_n_moved','the_energy_moved_frac', ...
    'the_floor_ideal_linear','the_floor_displaced_linear','the_predicted_increment_dB', ...
    'the_energy_total','the_Q','the_P','the_noise_sha256','the_y_sha256'};
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:size(rows,1)
    ncol = size(rows,2);
    assert(ncol==numel(hdr),'CFO:WRITE', ...
        'the diagnostic row has %d fields, expected %d',ncol,numel(hdr));
    cells = cell(1,ncol);
    for j = 1:ncol
        cells{j} = local_str(rows{i,j});
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
end
% ------------------------------------------------------------------------
function s = local_str(v)
if ischar(v)
    s = v;
elseif isnumeric(v) && isscalar(v)
    if isnan(v), s = 'NaN'; else, s = num2str(v,'%.17g'); end
else
    s = '';
end
s = strrep(s,'"','""');
if contains(s,',') || contains(s,'"') || contains(s,sprintf('\n'))
    s = ['"' s '"'];
end
end
