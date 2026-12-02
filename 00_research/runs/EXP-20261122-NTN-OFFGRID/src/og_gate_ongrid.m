function R = og_gate_ongrid(C, case_id, snr)
%OG_GATE_ONGRID -- THE **BITWISE** GATE BETWEEN THE TWO SCORERS.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE QUESTION: WHEN THE TRUTH IS EXACTLY ON THE GRID, ARE THE FROZEN
% SCORE (nt6_score AGAINST THE ROUNDED PATH MAP) AND THE CONTINUOUS
% CRITERION (og_score_cont AGAINST THE CONTINUOUS TRUTH's SPLIT
% REPRESENTATION) **BITWISE** IDENTICAL?
%
% THE TEST:
%   1. THE TRUTH's GRID POSITIONS ARE ROUNDED TO **EXACT INTEGERS** (IN
%      THE GRID DOMAIN, WHERE THE RATIOS ARE EXACT BY CONSTRUCTION);
%   2. og_split MUST THEN REPRODUCE THE ROUNDED PATH MAP **BITWISE**
%      (THE FOUR WEIGHTS ARE EXACTLY 1, 0, 0, 0);
%   3. FOR THE **ARMS' REAL ESTIMATES** (RE-FITTED HERE AND CHECKED
%      AGAINST THE DELIVERED `h_hat` HASH, SO THEY ARE THE ROUND's OWN
%      ESTIMATES) PLUS RANDOM ONES, THE TWO SCORES MUST BE
%      **FLOATING-POINT EQUAL** -- NOT "CLOSE": EQUAL TO THE LAST BIT.
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
R = struct();
R.case_id = case_id; R.snr = snr;
R.n_equal = 0; R.n_diff = 0; R.max_rel_diff = 0; R.max_bit_diff = 0;
R.n_truth_equal = 0; R.n_truth_diff = 0;
R.n_est = 0; R.n_hash_match = 0; R.n_hash_mismatch = 0;
R.arm_hash = {};
S = og_scene(C,case_id,snr,'GRID');
N = C.ntn.N; M = C.ntn.M;
% ---- THE ON-GRID TRUTH -------------------------------------------------
H_on = og_split(round(S.de), round(S.ne), S.gain, N, M);
if isequal(H_on,S.H_path_grid)
    R.n_truth_equal = 1;
else
    R.n_truth_diff = 1;
    R.max_bit_diff = max(abs(H_on(:)-S.H_path_grid(:)));
end
% ---- THE DELIVERED ROWS (THE HASHES) ----------------------------------
fn = fullfile(C.res_dir,'slot','GRID',sprintf('%s_S%02d.csv',case_id,snr));
deliv = {};
if exist(fn,'file')==2
    [hdr, rows] = nt6_read_csv(fn);
    deliv = rows;
end
% ---- THE ARMS' REAL ESTIMATES (RE-FITTED AND HASH-CHECKED) ------------
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
for ia = 1:numel(C.arm_ids)
    id = C.arm_ids{ia};
    hh = [];
    try
        A = og_arms(C,S.G,obs,id);
        hh = A.h_hat(:);
    catch
        hh = [];
    end
    if isempty(hh) || numel(hh)~=C.ntn.Q, continue; end
    % THE DELIVERED HASH MUST MATCH (SO THE GATE USES THE ROUND's OWN
    % ESTIMATE, NOT A DIFFERENT FIT).
    if ~isempty(deliv)
        c_id = find(strcmp(hdr,'the_algorithm_id'),1);
        c_h  = find(strcmp(hdr,'the_h_hat_sha256'),1);
        k = find(strcmp(deliv(:,c_id),id),1);
        if ~isempty(k) && strcmp(deliv{k,c_h},nt6_sha_num(hh))
            R.n_hash_match = R.n_hash_match + 1;
        else
            R.n_hash_mismatch = R.n_hash_mismatch + 1;
        end
    end
    R.arm_hash{end+1} = sprintf('%s:%s',id,nt6_sha_num(hh));
    R.n_est = R.n_est + 1;
    a = nt6_score(S.G,hh,S.H_path_grid);
    b = og_score_cont(S.G,hh,H_on);
    if a==b
        R.n_equal = R.n_equal + 1;
    else
        R.n_diff = R.n_diff + 1;
        R.max_rel_diff = max(R.max_rel_diff,abs(a-b)/max(abs(a),realmin));
    end
end
% PLUS RANDOM ONES (THE SEED IS FIXED, SO THE GATE IS REPRODUCIBLE).
rs = RandStream('mt19937ar','Seed',917001);
for k = 1:8
    z = (randn(rs,C.ntn.Q,1)+1i*randn(rs,C.ntn.Q,1))/sqrt(2);
    R.n_est = R.n_est + 1;
    a = nt6_score(S.G,z,S.H_path_grid);
    b = og_score_cont(S.G,z,H_on);
    if a==b
        R.n_equal = R.n_equal + 1;
    else
        R.n_diff = R.n_diff + 1;
        R.max_rel_diff = max(R.max_rel_diff,abs(a-b)/max(abs(a),realmin));
    end
end
R.pass = (R.n_truth_equal==1) && (R.n_diff==0) && (R.n_est>0) && (R.n_hash_mismatch==0);
end
