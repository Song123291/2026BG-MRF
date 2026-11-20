function R = nt6_smoke(C, case_id, snr)
%NT6_SMOKE -- THE SIX ARMS ON ONE NTN CASE: DOES THE PORT RUN, AND WHAT
%DOES IT COST?
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM
%
% THE SMOKE IS **NOT** PART OF THE FORMAL SLOTS (CARD Sec.9): IT IS THE
% PORT'S ACCEPTANCE. IT ANSWERS THREE QUESTIONS:
%   (1) DOES EVERY ARM RUN ON THE NTN GRID (Q = 340, P = 238);
%   (2) WHAT IS THE FULL-GRID NMSE OF EACH ARM ON THAT CASE;
%   (3) WHAT DOES EACH ARM COST (THE WALL CLOCK PER CASE), WHICH IS THE
%       INPUT OF THE BUDGET ESTIMATE OF CARD RISK R7.
R = struct();
S = nt6_scene_ntn(C, case_id, snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
R.case_id = case_id; R.snr = snr; R.Q = S.Q; R.P = S.P;
R.rows = {};
for ia = 1:numel(C.arm_ids)
    id = C.arm_ids{ia};
    arm = C.arm_names{ia};
    t0 = tic;
    failed = false; fid = ''; msg = '';
    try
        Ra = nt6_arms(C,S.G,obs,id);
    catch err
        failed = true; fid = err.identifier; msg = err.message;
        Ra = struct();
    end
    w = toc(t0);
    nmse = NaN; nmse_db = NaN; iters = NaN; st = 'ok'; reason = '';
    if failed
        st = 'failed'; reason = ['EXCEPTION ' fid ': ' msg];
    else
        if isempty(Ra.h_hat) || numel(Ra.h_hat)~=S.Q
            st = 'failed'; reason = 'the estimate has the wrong length';
        elseif ~all(isfinite(Ra.h_hat(:)))
            st = 'failed'; reason = 'a nonfinite estimate';
        else
            nmse = nt6_score(S.G,Ra.h_hat,S.H_path_grid);
            nmse_db = 10*log10(max(nmse,realmin));
            iters = Ra.iters;
            if isfield(Ra,'status') && ~strcmp(Ra.status,'ok'), st = Ra.status; end
            if isempty(reason) && isfield(Ra,'stop_reason'), reason = Ra.stop_reason; end
        end
    end
    R.rows(end+1,:) = {arm, id, nmse, nmse_db, iters, st, w, reason}; %#ok<AGROW>
end
R.n_fail = sum(strcmp(R.rows(:,6),'failed'));
end
