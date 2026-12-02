function R = og_smoke_upstream(C, case_id, snr)
%OG_SMOKE_UPSTREAM -- THE GRID WORLD MUST BE THE UPSTREAM, BIT FOR BIT.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE **GRID WORLD** IS THE CONTROL: ITS OBSERVATION MUST BE **BITWISE**
% THE UPSTREAM's. THE UPSTREAM's DELIVERED ROWS CARRY THE INPUT HASH OF
% THE OBSERVATION THEY SAW, SO THE HASH IS COMPARED ROW BY ROW AGAINST
% THE HASH OF THE REBUILT GRID OBSERVATION. A MISMATCH IS A HARD ERROR:
% THE COMPARISON WOULD NOT BE PAIRED AND THE GRID WORLD WOULD NOT BE THE
% UPSTREAM.
%
% THE THREE UPSTREAM ROUNDS ARE READ-ONLY:
%   EXP-20261120-NTN-SIX-ARM-CURVE (E-SBL, PC-SBL, BG, BG+MRF)
%   EXP-20261122-NTN-PCREL         (PC-SBL(paper_rel))
%   EXP-20261122-NTN-PCVARIANTS    (PC-SBL(paper), PC-SBL(no-coupling))
R = struct();
key = sprintf('%s_S%02d',case_id,snr);
S = og_scene(C,case_id,snr,'GRID');
R.input_sha = S.input_sha;
srcs = {C.curve_case, C.pcrel_case, C.pcvar_case};
names = {'EXP-20261120-NTN-SIX-ARM-CURVE','EXP-20261122-NTN-PCREL', ...
         'EXP-20261122-NTN-PCVARIANTS'};
R.n_checked = 0; R.n_match = 0; R.n_mismatch = 0;
R.mismatches = {};
for i = 1:numel(srcs)
    fn = fullfile(srcs{i},[key '.csv']);
    if exist(fn,'file')~=2
        R.mismatches{end+1} = sprintf('%s: the slot file %s is missing',names{i},fn); %#ok<AGROW>
        continue;
    end
    [hdr, rows] = nt6_read_csv(fn);
    c_sha = find(strcmp(hdr,'the_input_sha256'),1);
    c_arm = find(strcmp(hdr,'the_algorithm_id'),1);
    for j = 1:size(rows,1)
        R.n_checked = R.n_checked + 1;
        if strcmp(rows{j,c_sha},S.input_sha)
            R.n_match = R.n_match + 1;
        else
            R.n_mismatch = R.n_mismatch + 1;
            R.mismatches{end+1} = sprintf('%s/%s: %s',names{i},rows{j,c_arm}, ...
                rows{j,c_sha}); %#ok<AGROW>
        end
    end
end
fprintf('  SMOKE upstream hash: %d rows, %d match, %d mismatch\n', ...
    R.n_checked,R.n_match,R.n_mismatch);
assert(R.n_mismatch==0,'OG:SMOKE', ...
    'the GRID world is NOT the upstream: %s',strjoin(R.mismatches,'; '));
end
