% STATS_FULL_COMPARE_R3 — full five-arm comparison statistics for the
% current_program_r2 GAMP revision (V599-UAMP5 v2, R3 / FULL_COMPARE).
%
% WHAT IT IS
%   A pure statistics/comparison layer over ONE finished run directory
%   <input_dir>/persample_v2.csv. It runs NO estimator, generates NO channel,
%   NO noise and NO observation, and never modifies anything upstream. Its only
%   random draw is the registered bootstrap cluster index (see P6 below).
%
% IDENTITY IS NEVER HARDCODED
%   Arm keys / display names / engines / inner-budget text all come from
%   config/arm_identity_v2r1.m (single source, gated by r2_preflight P3).
%   Channel seeds / SNR grid / bootstrap seed / B come from the read-only
%   frozen asset assets/protocol_v2.mat.
%
% CALIBERS (never mixed; see P.calibers in the frozen protocol)
%   a = mean_c[ 10*log10(NMSE_linear_c) ]     (per-channel dB, then average)
%   b = 10*log10( mean_c[ NMSE_linear_c ] )   (linear pooled, then dB)
%   b >= a is asserted (Jensen) for every (arm,SNR) and every OVERALL cell.
%
% P6 — PRE-RNG STATISTICAL-RESOURCE GATE (runs BEFORE the bootstrap rng, same
%   contract as stats_v2r1 P6' / U5R2:P6_*):
%   U5F3:P6_BOOTSTAT  bootstrap.seed == 982001 && bootstrap.B == 5000
%   U5F3:P6_OUTROOT   canonical path of the input dir is inside this project's
%                     results tree. Default location (no override): exactly
%                     <ROOT>/results/CURRENT_PROGRAM_R2, the same rule
%                     stats_v2r1 applies. An explicit `input_dir` workspace
%                     override (self-test / fixture use only) widens the rule to
%                     <ROOT>/results and PRINTS A LOUD P6_OUTROOT_OVERRIDE
%                     line, so a run that used the override is visible in
%                     fc_checkpoints.txt and cannot be presented as canonical.
%                     It does not relax containment: a path outside
%                     <ROOT>/results is still refused.
%
% BOOTSTRAP (paired on identical channel clusters)
%   If <input_dir>/stats_v2r1/bootstrap_idx_v2r1.mat exists it is REUSED, and
%   is additionally asserted to be byte-equal to the canonical
%   rng(982001,'twister'); randi([1 300],5000,300) draw (the rng state is saved
%   and restored around that verification draw, so no stream is disturbed).
%   Otherwise the index is constructed from the registered seed and saved into
%   this script's own output directory. This file contains no other rng call.
%
% TOLERANCES (declared here, before any calculation; none is widened later)
%   TOL_DB_LINK   1e-12  |NMSE_dB - 10*log10(NMSE_linear)|            (gate 3)
%   TOL_DB_RECOMP 1e-12  nested-loop point estimate vs vectorized      (gate 10)
%   TOL_DB_REPL   1e-12  nested-loop bootstrap replicate vs vectorized (gate 10)
%   TOL_JENSEN    1e-10  min(b - a) >= -TOL                            (gate 5)
% ---------------------------------------------------------------------------
sd  = fileparts(mfilename('fullpath'));        % <pkg>/common
pkg = fileparts(sd);                            % current_program_r2
root= fileparts(pkg);                           % project ROOT
addpath(fullfile(pkg,'config'));                % arm_identity_v2r1

% ---- 1. run id / input resolution -------------------------------------------
if ~exist('run_id','var') || isempty(run_id)
    run_id = getenv('CURRENT_PROGRAM_RUNID');
end
run_id = char(string(run_id));
assert(~isempty(run_id),'U5F3:RUN_ID', ...
    'run_id required: set workspace variable run_id or env CURRENT_PROGRAM_RUNID');
use_override = exist('input_dir','var') && ~isempty(input_dir);
if use_override
    src = char(string(input_dir));
else
    src = fullfile(root,'results','CURRENT_PROGRAM_R2',run_id);
end
dst = fullfile(src,'stats_full_r3');
% P6_OUTROOT is evaluated HERE, before ANY directory is created, so a refused
% input path leaves no trace on disk. Nothing below may be reached if it fails.
src_c   = char(java.io.File(src).getCanonicalPath());
root_c  = char(java.io.File(root).getCanonicalPath());
if use_override
    allowed = fullfile(root_c,'results');
else
    allowed = fullfile(root_c,'results','CURRENT_PROGRAM_R2');
end
allowed = [allowed filesep];
assert(strncmpi(src_c,allowed,numel(allowed)), ...
    'U5F3:P6_OUTROOT','stats input dir not under %s',allowed);
assert(exist(src,'dir')==7, 'U5F3:NO_INPUT', 'input run directory does not exist: %s',src);
assert(exist(dst,'dir')~=7 && exist(dst,'file')==0, ...
    'U5F3:REFUSE_OVERWRITE','full-compare stats output directory already exists: %s',dst);
mkdir(dst);

fid_ck = fopen(fullfile(dst,'fc_checkpoints.txt'),'w');
assert(fid_ck>0, 'U5F3:CHECKPOINT_LOG', ...
    'cannot open checkpoint file in %s',dst);
diary(fullfile(dst,'fc_log_r3.txt'));
n_gate = 0;                                       % gates actually reported PASS
try
    fprintf('FC_R3 run_id=%s\nsrc=%s\ndst=%s\n',run_id,src,dst);
    fprintf('FC_R3 canonical-input-override=%d\n',double(use_override));
    local_gate(fid_ck,'P1_INPUT','INFO','src=%s',src);
    if use_override
        local_gate(fid_ck,'P6_OUTROOT_OVERRIDE','WARN', ...
            'EXPLICIT input_dir OVERRIDE in use - this is NOT a canonical run path');
    end

    % ---- 2. P6 pre-rng statistical-resource gate (BEFORE any rng) ----------
    % P6_OUTROOT was already enforced above, before mkdir; re-reported here so
    % the checkpoint file carries the full gate list.
    P = load(fullfile(pkg,'assets','protocol_v2.mat'));
    assert(strcmp(P.status,'FROZEN'),'U5F3:PROTOCOL', ...
        'assets/protocol_v2.mat is not marked FROZEN');
    assert(P.bootstrap.seed==982001 && P.bootstrap.B==5000, ...
        'U5F3:P6_BOOTSTAT','bootstrap seed/B are not the registered replay values');
    assert(strncmpi(src_c,allowed,numel(allowed)), ...
        'U5F3:P6_OUTROOT','stats input dir not under %s',allowed);
    n_gate=n_gate+1; local_gate(fid_ck,'P6_BOOTSTAT','PASS','seed=%d B=%d',P.bootstrap.seed,P.bootstrap.B);
    n_gate=n_gate+1; local_gate(fid_ck,'P6_OUTROOT','PASS', ...
        'canonical input under %s (enforced before any mkdir)',allowed);

    % ---- 3. inputs ----------------------------------------------------------
    seeds = P.chan_seeds(:); snrs = P.model.snrs(:);
    nC=numel(seeds); nS=numel(snrs); B=P.bootstrap.B;
    arms     = arm_identity_v2r1('current_keys');
    dispname = arm_identity_v2r1('display_names');
    engines  = arm_identity_v2r1('engines');
    budtext  = arm_identity_v2r1('inner_budget_text');
    nA = numel(arms);
    assert(nC==300 && nS==7 && nA==5 && B==5000, 'U5F3:DIM', ...
        'unexpected frozen shape (nC=%d nS=%d nA=%d B=%d)',nC,nS,nA,B);
    assert(numel(dispname)==nA && numel(engines)==nA && numel(budtext)==nA, ...
        'U5F3:ARMID','identity table length mismatch');
    assert(numel(unique(arms))==nA && numel(unique(dispname))==nA, ...
        'U5F3:ARMID','identity keys/display names not unique');

    % NOTE on the explicit Delimiter: arm_budgets.csv / fc_timing.csv / fc_overall.csv
    % carry the registered inner-budget text VERBATIM, which contains commas inside
    % a quoted field. That is RFC-4180 correct, but MATLAB's readtable delimiter
    % sniffer mis-detects such a file. Specifying the delimiter removes the guess;
    % no field content is altered.
    T = readtable(fullfile(src,'persample_v2.csv'),'TextType','string','Delimiter',',');
    need = {'chan_seed','snrp_dB','arm','engine','obs_id','NMSE_linear','NMSE_dB', ...
            'iters','stop_reason','cost_s','cost_prep_s','cost_iter_s','algorithm_version'};
    assert(all(ismember(need,T.Properties.VariableNames)),'U5F3:SCHEMA', ...
        'persample_v2.csv is missing a required column');
    nRow = height(T);
    assert(nRow==nC*nS*nA,'U5F3:NROW', ...
        'persample_v2.csv has %d rows, expected %d',nRow,nC*nS*nA);

    % index every row into (channel, snr, arm) 1-based
    [us,~,ci] = unique(T.chan_seed);
    assert(numel(us)==nC && all(us==seeds),'U5F3:SEEDS', ...
        'chan_seed column is not exactly the registered seed grid');
    [uss,~,si] = unique(T.snrp_dB);
    assert(numel(uss)==nS && isequal(uss(:),snrs(:)),'U5F3:SNRS', ...
        'snrp_dB column is not exactly the registered SNR grid');
    ai = zeros(nRow,1);
    for a=1:nA, ai(T.arm==arms{a}) = a; end
    assert(all(ai>=1),'U5F3:ARMCOL', ...
        'arm column contains keys outside arm_identity_v2r1(''current_keys'')');
    kid = (ci-1)*nS*nA + (si-1)*nA + ai;
    assert(all(kid>=1) && all(kid<=nC*nS*nA),'U5F3:KEYID','key index out of range');

    % completeness / duplicate / extra accounting (reported, then asserted)
    cnt   = accumarray(kid,1);
    n_dup = sum(cnt>1); n_extra=sum(cnt(cnt>1)-1); n_miss=sum(cnt==0);
    local_gate(fid_ck,'G3_KEYS','INFO', ...
        'rows=%d missing=%d extra=%d duplicate_keys=%d',nRow,n_miss,n_extra,n_dup);
    assert(n_miss==0 && n_extra==0 && n_dup==0,'U5F3:KEYS', ...
        '(seed,snr,arm) coverage broken: missing=%d extra=%d duplicate=%d',n_miss,n_extra,n_dup);
    n_gate=n_gate+1; local_gate(fid_ck,'G3_KEYS','PASS', ...
        'rows=%d, every (seed,snr,arm) exactly once',nRow);

    % raw NMSE legality + dB link
    nl = T.NMSE_linear; nd = T.NMSE_dB;
    assert(all(isfinite(nl)) && all(nl>0),'U5F3:NONFINITE', ...
        'NMSE_linear contains non-finite or non-positive values');
    assert(all(isfinite(nd)),'U5F3:NONFINITE','NMSE_dB contains non-finite values');
    TOL_DB_LINK = 1e-12;
    db_link = max(abs(nd - 10*log10(nl)));
    assert(db_link<=TOL_DB_LINK,'U5F3:DBLINK', ...
        'NMSE_dB != 10*log10(NMSE_linear), max |dev| = %.3e dB (tol %.1e)',db_link,TOL_DB_LINK);
    n_gate=n_gate+1; local_gate(fid_ck,'G3_DBLINK','PASS', ...
        'max|dev|=%.3e dB tol=%.1e',db_link,TOL_DB_LINK);

    % per-cell row index (channel-major, deterministic)
    cidx = zeros(nC,nS,nA);
    for k=1:nRow, cidx(ci(k),si(k),ai(k)) = k; end
    NMSE = zeros(nC,nS,nA); COST = zeros(nC,nS,nA); PREP = zeros(nC,nS,nA);
    ITER = zeros(nC,nS,nA); ITRS = zeros(nC,nS,nA); OBSV= zeros(nC,nS,nA);
    SR = cell(nC,nS,nA); EN = cell(nC,nS,nA); AV = cell(nC,nS,nA);
    for a=1:nA
        for s=1:nS
            for c=1:nC
                k = cidx(c,s,a);
                NMSE(c,s,a)=nl(k); COST(c,s,a)=T.cost_s(k); PREP(c,s,a)=T.cost_prep_s(k);
                ITER(c,s,a)=T.iters(k);  ITRS(c,s,a)=T.cost_iter_s(k); OBSV(c,s,a)=T.obs_id(k);
                SR{c,s,a}=local_text(T.stop_reason,k);
                EN{c,s,a}=local_text(T.engine,k);
                AV{c,s,a}=local_text(T.algorithm_version,k);
            end
        end
    end
    n_gate=n_gate+1; local_gate(fid_ck,'G3_COVERAGE','PASS', ...
        'every (arm,SNR) cell has exactly %d channels',nC);

    % ---- 4. shared-observation gate -----------------------------------------
    SO = readtable(fullfile(src,'shared_observation.csv'),'TextType','string','Delimiter',',');
    assert(height(SO)==nC*nS,'U5F3:OBSROWS', ...
        'shared_observation.csv has %d rows, expected %d',height(SO),nC*nS);
    assert(all(SO.n_arms==nA),'U5F3:OBSNARMS', ...
        'shared_observation.csv reports a cell without exactly %d arms',nA);
    assert(all(SO.n_distinct_obs_id==1),'U5F3:OBSDIST', ...
        'shared_observation.csv reports a cell with >1 distinct obs_id');
    n_bad_cell=0; n_bad_engine=0;
    % Shared-observation contract: WITHIN one (chan_seed,snrp) cell the five arms
    % must carry ONE identical obs_id. (obs_id legitimately differs ACROSS cells:
    % it is the noise seed of that cell's observation.) Constancy is therefore
    % checked along the ARM axis, never along the channel axis.
    for c=1:nC
        for s=1:nS
            if numel(unique(OBSV(c,s,:)))~=1, n_bad_cell=n_bad_cell+1; end
        end
    end
    for a=1:nA
        u = local_unique_cells(EN(:,:,a));
        assert(numel(u)==1 && strcmp(u{1},engines{a}),'U5F3:ENGINE_MAP', ...
            'arm %s carries engine(s) inconsistent with arm_identity_v2r1',arms{a});
        for s=1:nS
            for c=1:nC
                if ~strcmp(EN{c,s,a},engines{a}), n_bad_engine=n_bad_engine+1; end
            end
        end
        u2 = local_unique_cells(AV(:,:,a));
        assert(numel(u2)==1,'U5F3:AV_MAP', ...
            'arm %s carries more than one algorithm_version string',arms{a});
    end
    sok=0;
    for c=1:nC
        for s=1:nS
            r = SO.chan_seed==seeds(c) & SO.snrp_dB==snrs(s);
            if nnz(r)==1 && SO.obs_id(r)==OBSV(c,s,1), sok=sok+1; end
        end
    end
    assert(n_bad_cell==0,'U5F3:OBS_SHARED', ...
        '%d of %d (seed,snr) cells carry >1 distinct obs_id across the five arms in persample_v2.csv', ...
        n_bad_cell,nC*nS);
    assert(n_bad_engine==0,'U5F3:ENGINE_MAP', ...
        '%d rows carry an engine inconsistent with the identity table',n_bad_engine);
    assert(sok==nC*nS,'U5F3:OBS_CROSS', ...
        'shared_observation.csv obs_id disagrees with persample_v2.csv in %d of %d cells', ...
        nC*nS-sok,nC*nS);
    n_gate=n_gate+1; local_gate(fid_ck,'G4_SHARED_OBS','PASS', ...
        'rows=%d n_arms=%d n_distinct_obs_id=1 all cells; persample_v2.csv carries one identical obs_id across the 5 arms in all %d (seed,snr) cells; engine map consistent', ...
        height(SO),nA,nC*nS);

    % ---- 5. point estimates, both calibers, never mixed ---------------------
    pointA = zeros(nS,nA); pointB = zeros(nS,nA);
    for a=1:nA
        for s=1:nS
            x = NMSE(:,s,a);
            pointA(s,a) = mean(10*log10(x));
            pointB(s,a) = 10*log10(mean(x));
        end
    end
    ovA = zeros(1,nA); ovB = zeros(1,nA);
    for a=1:nA
        x = NMSE(:,:,a);
        ovA(a) = mean(10*log10(x(:)));
        ovB(a) = 10*log10(mean(x(:)));
    end
    TOL_JENSEN = 1e-10;
    jmin = min([pointB(:)-pointA(:); ovB(:)-ovA(:)]);
    assert(jmin>=-TOL_JENSEN,'U5F3:JENSEN', ...
        'caliber b < caliber a by %.3e dB (tol %.1e): the two calibers are inconsistent', ...
        -jmin,TOL_JENSEN);
    n_gate=n_gate+1; local_gate(fid_ck,'G5_JENSEN','PASS', ...
        'min(b-a)=%+.3e dB tol=%.1e (all 35 per-SNR cells + 5 OVERALL)',jmin,TOL_JENSEN);

    % ---- 6. channel-cluster bootstrap (shared IDX, explicit replicate axis) --
    bidx_file = fullfile(src,'stats_v2r1','bootstrap_idx_v2r1.mat');
    st_before = rng;                                 % preserve any caller stream
    IDX_canon = local_canon_index(P.bootstrap.seed,B,nC,st_before);
    if exist(bidx_file,'file')==2
        L = load(bidx_file);
        assert(isfield(L,'IDX'),'U5F3:IDX_LOAD', ...
            '%s exists but carries no variable IDX',bidx_file);
        IDX = L.IDX;
        assert(isequal(size(IDX),[B nC]),'U5F3:IDX_LOAD', ...
            'reused bootstrap index has size %s, expected [%d %d]', ...
            mat2str(size(IDX)),B,nC);
        assert(all(IDX(:)>=1 & IDX(:)<=nC & IDX(:)==fix(IDX(:))), ...
            'U5F3:IDX_LOAD','reused bootstrap index has entries outside 1..%d',nC);
        assert(isequal(IDX,IDX_canon),'U5F3:IDX_LOAD', ...
            'reused bootstrap index is not the registered draw (seed %d, B %d, %d channels)', ...
            P.bootstrap.seed,B,nC);
        idx_src = sprintf('REUSED+verified %s',bidx_file);
    else
        IDX = IDX_canon;
        save('-v7',fullfile(dst,'bootstrap_idx_v2r1.mat'),'IDX');
        idx_src = sprintf('CONSTRUCTED rng(%d,''twister'')+randi([1 %d],%d,%d), saved to output dir', ...
            P.bootstrap.seed,nC,B,nC);
    end
    local_gate(fid_ck,'G6_IDX','INFO','%s',idx_src);
    n_gate=n_gate+1; local_gate(fid_ck,'G6_IDX','PASS','B=%d x nC=%d, integer in 1..%d',B,nC,nC);
    RA=zeros(B,nS,nA); RB=zeros(B,nS,nA); OA=zeros(B,nA); OB=zeros(B,nA);
    for a=1:nA
        for s=1:nS
            x = NMSE(:,s,a);            % nC x 1 column
            x = x(IDX);                 % SINGLE subscript -> B x nC (no flattening)
            assert(isequal(size(x),[B nC]),'U5F3:INDEX_SHAPE', ...
                'per-replicate indexing lost the replicate axis: size %s',mat2str(size(x)));
            RA(:,s,a)=mean(10*log10(x),2);
            RB(:,s,a)=10*log10(mean(x,2));
        end
        x = NMSE(:,:,a);                % nC x nS
        x = x(IDX(:),:);                % explicit channel-index flatten: B*nC x nS
        assert(isequal(size(x),[B*nC nS]),'U5F3:INDEX_SHAPE', ...
            'OVERALL indexing shape %s, expected [%d %d]',mat2str(size(x)),B*nC,nS);
        x = reshape(x,B,nC,nS);         % restore 5000 replicates x 300 channels x 7 SNR
        OA(:,a)=mean(10*log10(x),[2 3]);
        OB(:,a)=10*log10(mean(x,[2 3]));
    end
    n_gate=n_gate+1; local_gate(fid_ck,'G6_REPLICATE_SHAPE','PASS', ...
        'B=%d replicates x nC=%d channels x nS=%d SNR, replicate axis explicitly preserved',B,nC,nS);

    % ---- 7. pairwise differences on the SAME clusters -----------------------
    TOT = nchoosek(nA,2)*nS*2;  TOT15 = nchoosek(nA,2)*2;
    ip = 0; Cpw = cell(TOT,8); k15 = 0; C15 = cell(TOT15,8);
    for i=1:nA-1
        for j=i+1:nA
            for s=1:nS
                for cal=1:2
                    ip=ip+1;
                    if cal==1
                        pt = pointA(s,i)-pointA(s,j);
                        q  = RA(:,s,i)-RA(:,s,j);
                        calname='a';
                    else
                        pt = pointB(s,i)-pointB(s,j);
                        q  = RB(:,s,i)-RB(:,s,j);
                        calname='b';
                    end
                    c = prctile(q,[2.5 97.5]);
                    is15 = abs(snrs(s)-15)<1e-12;
                    Cpw(ip,:)={snrs(s),calname,arms{i},arms{j},pt,c(1),c(2),is15};
                    if is15
                        k15=k15+1; C15(k15,:)=Cpw(ip,:);
                    end
                end
            end
        end
    end
    assert(ip==TOT && k15==TOT15,'U5F3:PAIRROWS', ...
        'pairwise table rows: %d full / %d at 15 dB, expected %d / %d', ...
        ip,k15,TOT,TOT15);
    PWN = {'snrp_dB','caliber','arm_i','arm_j','diff','lo','hi','is_15dB'};
    PW  = cell2table(Cpw,'VariableNames',PWN);
    P15 = cell2table(C15 ,'VariableNames',PWN);
    n_gate=n_gate+1; local_gate(fid_ck,'G7_PAIRWISE','PASS', ...
        '%d arm pairs x %d SNR x 2 calibers = %d rows (%d at exactly 15 dB)', ...
        nchoosek(nA,2),nS,TOT,k15);

    % ---- 8. timing table ----------------------------------------------------
    AB = readtable(fullfile(src,'arm_budgets.csv'),'TextType','string','Delimiter',',');
    assert(height(AB)==nA,'U5F3:BUDGET_ROWS', ...
        'arm_budgets.csv has %d rows, expected %d',height(AB),nA);
    outer_budget = zeros(1,nA); inner_budget = cell(1,nA);
    for a=1:nA
        r = AB.arm==arms{a};
        assert(nnz(r)==1,'U5F3:BUDGET_KEYS', ...
            'arm_budgets.csv does not carry exactly one row for arm %s',arms{a});
        assert(AB.display_name(r)==dispname{a} && AB.engine(r)==engines{a}, ...
            'U5F3:BUDGET_KEYS', ...
            'arm_budgets.csv display_name/engine disagree with arm_identity_v2r1 for %s',arms{a});
        assert(strcmp(local_text(AB.inner_budget,r),budtext{a}), ...
            'U5F3:BUDGET_TEXT', ...
            'arm_budgets.csv inner_budget text disagrees with arm_identity_v2r1 for %s',arms{a});
        outer_budget(a) = AB.outer_budget(r);
        inner_budget{a} = budtext{a};
    end
    assert(all(outer_budget==outer_budget(1)) && outer_budget(1)==30, ...
        'U5F3:OUTER_BUDGET', ...
        'outer_budget must be the registered uniform 30 for all five arms (got %s)', ...
        mat2str(outer_budget));
    % prep split: arm 1 instruments its decomposition separately; arms 2-5 do not
    % and report cost_prep_s = NaN, which means NOT INSTRUMENTED, never zero.
    prep_ok = true;
    for a=1:nA
        for s=1:nS
            if a==1
                if ~all(isfinite(PREP(:,s,a))), prep_ok=false; end
            else
                if ~all(isnan(PREP(:,s,a))), prep_ok=false; end
            end
        end
    end
    assert(prep_ok,'U5F3:TIMING_SPLIT', ...
        'cost_prep_s does not follow the registered pattern (arm 1 finite, arms 2-5 NaN = not instrumented)');
    n_gate=n_gate+1; local_gate(fid_ck,'G8_BUDGETS','PASS', ...
        'outer_budget=30 for all 5 arms; inner_budget text carried from arm_identity_v2r1 (same outer budget != same compute)');

    % ---- 9. convergence / anomaly accounting (record, never delete) ---------
    n_anom = 0;
    for a=1:nA
        for s=1:nS
            itv=ITER(:,s,a);
            bad = ~isfinite(itv) | itv<1 | itv>30 | ~isfinite(COST(:,s,a)) | COST(:,s,a)<0 ...
                | ~isfinite(ITRS(:,s,a)) | ITRS(:,s,a)<0;
            for c=1:nC, bad(c) = bad(c) || isempty(SR{c,s,a}); end
            n_anom = n_anom + sum(bad);
        end
    end
    if n_anom>0
        error('U5F3:ANOMALY', ...
            ['%d anomalous records (non-finite iters/cost, iters outside 1..30, ' ...
             'empty stop_reason). Records are NEVER dropped; abort loudly.'],n_anom);
    end

    % ---- output tables ------------------------------------------------------
    Ctim = cell(nS*nA,15); Cper = cell(nS*nA,20); Cconv = cell(0,4);
    kk=0; kp=0;
    for a=1:nA
        for s=1:nS
            cst = COST(:,s,a); itv = ITER(:,s,a);
            mcs = mean(cst);
            if a==1, pf = mean(PREP(:,s,a))/mcs; else, pf = NaN; end
            u = local_unique_cells(SR(:,s,a));
            kk=kk+1;
            Ctim(kk,:)={arms{a},dispname{a},engines{a},snrs(s),mcs,median(cst), ...
                prctile(cst,95),mean(PREP(:,s,a)),mean(ITRS(:,s,a)),a==1,pf, ...
                mean(itv),sum(cst>=0.075),outer_budget(a),inner_budget{a}};
            cA = prctile(RA(:,s,a),[2.5 97.5]); cB = prctile(RB(:,s,a),[2.5 97.5]);
            kp=kp+1;
            Cper(kp,:)={arms{a},snrs(s),nC,pointA(s,a),cA(1),cA(2),pointB(s,a), ...
                cB(1),cB(2),mcs,median(cst),mean(PREP(:,s,a)),mean(ITRS(:,s,a)), ...
                a==1,mean(itv),min(itv),max(itv),sum(itv>=30),sum(itv<30),strjoin(u,'|')};
            for t=1:numel(u)
                Cconv(end+1,:)={arms{a},snrs(s),u{t},sum(strcmp(SR(:,s,a),u{t}))}; %#ok<SAGROW>
            end
        end
    end
    Cover = cell(nA,16);
    for a=1:nA
        cA=prctile(OA(:,a),[2.5 97.5]); cB=prctile(OB(:,a),[2.5 97.5]);
        Cover(a,:)={arms{a},dispname{a},engines{a},outer_budget(a),inner_budget{a}, ...
            nC*nS,ovA(a),cA(1),cA(2),ovB(a),cB(1),cB(2), ...
            mean(COST(:,:,a),'all'),mean(PREP(:,:,a),'all'),mean(ITRS(:,:,a),'all'),a==1};
    end
    TIM = cell2table(Ctim,'VariableNames',{'arm','display_name','engine','snrp_dB','mean_cost_s', ...
        'median_cost_s','p95_cost_s','mean_cost_prep_s','mean_cost_iter_s', ...
        'prep_split_available','prep_fraction','mean_iters','n_75plus_ms', ...
        'outer_budget','inner_budget'});
    PER = cell2table(Cper,'VariableNames',{'arm','snrp_dB','n','a_dB','a_lo','a_hi','b_dB','b_lo','b_hi', ...
        'mean_cost_s','median_cost_s','mean_cost_prep_s','mean_cost_iter_s', ...
        'prep_split_available','mean_iters','min_iters','max_iters', ...
        'n_budget_exhausted','n_converged_early','stop_reasons'});
    OVR = cell2table(Cover,'VariableNames',{'arm','display_name','engine','outer_budget','inner_budget', ...
        'n','a_overall','a_lo','a_hi','b_overall','b_lo','b_hi','mean_cost_s', ...
        'mean_cost_prep_s','mean_cost_iter_s','prep_split_available'});
    CV  = cell2table(Cconv,'VariableNames',{'arm','snrp_dB','stop_reason','count'});
    n_gate=n_gate+1; local_gate(fid_ck,'G9_CONVERGENCE','PASS', ...
        'anomalies=0; fc_convergence.csv rows=%d (one per arm/SNR/distinct stop_reason)',size(Cconv,1));

    % ---- 10. independent recompute cross-check (explicit nested loops) ------
    TOL_DB_RECOMP = 1e-12; TOL_DB_REPL = 1e-12;
    d_pt = 0;
    for a=1:nA
        for s=1:nS
            sa=0; sl=0;
            for c=1:nC
                v=NMSE(c,s,a); sa=sa+10*log10(v); sl=sl+v;
            end
            d_pt=max([d_pt, abs(sa/nC - pointA(s,a)), abs(10*log10(sl/nC) - pointB(s,a))]);
        end
    end
    assert(d_pt<=TOL_DB_RECOMP,'U5F3:RECOMP_POINT', ...
        'nested-loop point estimate deviates by %.3e dB (tol %.1e)',d_pt,TOL_DB_RECOMP);
    d_rp = 0;
    for bsel=[1 2500 B]
        for a=1:nA
            for s=1:nS
                sa=0; sl=0;
                for c=1:nC
                    v=NMSE(IDX(bsel,c),s,a); sa=sa+10*log10(v); sl=sl+v;
                end
                d_rp=max([d_rp, abs(sa/nC - RA(bsel,s,a)), abs(10*log10(sl/nC) - RB(bsel,s,a))]);
            end
            so=0; ol=0;
            for c=1:nC
                for s=1:nS
                    v=NMSE(IDX(bsel,c),s,a); so=so+10*log10(v); ol=ol+v;
                end
            end
            d_rp=max([d_rp, abs(so/(nC*nS) - OA(bsel,a)), abs(10*log10(ol/(nC*nS)) - OB(bsel,a))]);
        end
    end
    assert(d_rp<=TOL_DB_REPL,'U5F3:REPL_REP', ...
        'nested-loop bootstrap replicate deviates by %.3e dB (tol %.1e)',d_rp,TOL_DB_REPL);
    n_gate=n_gate+1; local_gate(fid_ck,'G10_RECOMPUTE','PASS', ...
        'point max|dev|=%.3e dB tol=%.1e; bootstrap replicates b in {1,2500,%d} max|dev|=%.3e dB tol=%.1e', ...
        d_pt,TOL_DB_RECOMP,B,d_rp,TOL_DB_REPL);

    % ---- 11. outputs --------------------------------------------------------
    CK = cell(nRow,6); kk=0;
    for c=1:nC
        for s=1:nS
            for a=1:nA
                kk=kk+1;
                CK(kk,:)={seeds(c),snrs(s),arms{a},EN{c,s,a},OBSV(c,s,a),AV{c,s,a}};
            end
        end
    end
    K = cell2table(CK,'VariableNames',{'chan_seed','snrp_dB','arm','engine','obs_id','algorithm_version'});
    assert(height(K)==10500,'U5F3:OUT_ROWS','fc_keys.csv row count %d',height(K));
    writetable(K  ,fullfile(dst,'fc_keys.csv'));
    writetable(PER,fullfile(dst,'fc_per_snr.csv'));
    writetable(OVR,fullfile(dst,'fc_overall.csv'));
    writetable(PW ,fullfile(dst,'fc_pairwise_snr.csv'));
    writetable(P15,fullfile(dst,'fc_pairwise_15dB.csv'));
    writetable(TIM,fullfile(dst,'fc_timing.csv'));
    writetable(CV ,fullfile(dst,'fc_convergence.csv'));
    local_gate(fid_ck,'OUTPUTS','INFO', ...
        'fc_keys=%d fc_per_snr=%d fc_overall=%d fc_pairwise_snr=%d fc_pairwise_15dB=%d fc_timing=%d fc_convergence=%d', ...
        height(K),height(PER),height(OVR),height(PW),height(P15),height(TIM),height(CV));

    fprintf('\n== FC_R3 per-arm OVERALL ==\n');
    for a=1:nA
        fprintf('%-14s %-13s %-4s | a=%+8.4f [%+7.4f,%+7.4f]  b=%+8.4f [%+7.4f,%+7.4f]  meancost=%.4fs\n', ...
            arms{a},dispname{a},engines{a},OVR.a_overall(a),OVR.a_lo(a),OVR.a_hi(a), ...
            OVR.b_overall(a),OVR.b_lo(a),OVR.b_hi(a),OVR.mean_cost_s(a));
    end
    fprintf('\n== FC_R3 pairwise at exactly 15 dB (caliber a, positive = arm_i worse) ==\n');
    r15 = P15(strcmp(string(P15.caliber),'a'),:);
    assert(height(r15)==nchoosek(nA,2),'U5F3:PAIR15', ...
        'expected %d caliber-a rows at 15 dB, got %d',nchoosek(nA,2),height(r15));
    for k=1:height(r15)
        fprintf('%-14s - %-14s = %+7.4f dB [%+7.4f,%+7.4f]\n', ...
            char(string(r15.arm_i(k))),char(string(r15.arm_j(k))), ...
            r15.diff(k),r15.lo(k),r15.hi(k));
    end
    assert(n_gate==13,'U5F3:GATE_COUNT','expected 13 reported PASS gates, got %d',n_gate);
    fprintf('\nGATES: %d/13 PASS\n',n_gate);
    fprintf('TOLERANCES  dB_link=%.1e  dB_recompute=%.1e  dB_replicate=%.1e  jensen=%.1e\n', ...
        TOL_DB_LINK,TOL_DB_RECOMP,TOL_DB_REPL,TOL_JENSEN);
    fprintf(['NOTE  fc_timing.csv and fc_overall.csv carry inner_budget VERBATIM (it contains\n' ...
             '      commas inside a quoted field, RFC-4180 correct). MATLAB readtable must be\n' ...
             '      called with ''Delimiter'','','' on those two files; python/csv/Excel are fine.\n']);
    fprintf('=== V599_FULL_COMPARE_STATS_PASS ===\n');
catch err
    diary('off');
    if ishandle(fid_ck), fclose(fid_ck); end
    rethrow(err);
end
diary('off');
if ishandle(fid_ck), fclose(fid_ck); end

% ======================= local functions (END OF FILE) ======================
function local_gate(fid, id, status, varargin)
% One gate line, printed to console and to fc_checkpoints.txt at once.
msg = sprintf(varargin{:});
fprintf('GATE %-22s %-4s %s\n',id,status,msg);
fprintf(fid,'GATE %-22s %-4s %s\n',id,status,msg);
end

function t = local_text(col, i)
% One CSV text field as a plain char row (string / cell-of-char / categorical / char).
if iscell(col),   t = char(string(col{i})); return; end
if isstring(col), t = char(col(i));            return; end
if iscategorical(col), t = char(string(col(i))); return; end
assert(ischar(col),'U5F3:TEXT','expected a text column, got %s',class(col));
t = col(i,:);
end

function u = local_unique_cells(cc)
% Distinct char values of a cell-of-char slice, first-appearance order.
u = {};
for i=1:numel(cc)
    x = cc{i};
    if ~any(strcmp(u,x)), u{end+1} = x; end %#ok<AGROW>
end
end

function IDX = local_canon_index(seed, B, nC, st_before)
% Registered bootstrap cluster index: rng(seed,'twister'); randi([1 nC],B,nC).
% The caller's RNG state is restored right after, so verifying a reused index
% never disturbs any surrounding stream.
rng(seed,'twister');
IDX = randi([1 nC],B,nC);
rng(st_before);
end