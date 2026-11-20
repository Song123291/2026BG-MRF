% V599-UAMP5 V2R1: correct cluster-bootstrap replicate statistics.
% Reads frozen V2 rows; no estimator, channel generation or new RNG stream.
% Tolerances declared before calculation: CSV point estimates 1e-9 dB;
% explicit-replicate cross-check 1e-12 dB; Jensen b>=a to 1e-10 dB.
sd=fileparts(mfilename('fullpath'));
root=fileparts(fileparts(sd));   % measured: current_program/common x2 = project root
pkg=fileparts(sd);
% runID (path adaptation): workspace run_id > env CURRENT_PROGRAM_RUNID; required.
if ~exist('run_id','var') || isempty(run_id)
    run_id=getenv('CURRENT_PROGRAM_RUNID');
end
assert(~isempty(run_id),'U5R1:RUN_ID', ...
    'run_id required: set workspace variable run_id or env CURRENT_PROGRAM_RUNID');
% Old-CSV comparison input: optional flag, DEFAULT OFF (B decision, see B_ADAPTATION_DIFF.md).
if ~exist('compare_old','var'), compare_old=false; end
src=fullfile(root,'results','CURRENT_PROGRAM_R2',run_id);
dst=fullfile(src,'stats_v2r1');
assert(exist(dst,'dir')~=7 && exist(dst,'file')==0, ...
    'U5R1:REFUSE_OVERWRITE','stats output directory already exists: %s',dst);
mkdir(dst);
diary(fullfile(dst,'stats_log_v2r1.txt'));
try
    P=load(fullfile(pkg,'assets','protocol_v2.mat'));
    assert(strcmp(P.status,'FROZEN'),'U5R1:PROTOCOL');
    % R2 entry-layer P6 (CODE_RUNTIME_R2): statistical resource gate, runs BEFORE
    % the bootstrap rng call (original v1 line 76, shifted below by this block).
    % Registered replay values only; no rule relaxation.
    assert(P.bootstrap.seed==982001 && P.bootstrap.B==5000, ...
        'U5R2:P6_BOOTSTAT','bootstrap seed/B not the registered replay values');
    src_c=char(java.io.File(src).getCanonicalPath());
    root_c=char(java.io.File(root).getCanonicalPath());
    allowed=[fullfile(root_c,'results','CURRENT_PROGRAM_R2') filesep];
    assert(strncmpi(src_c,allowed,numel(allowed)), ...
        'U5R2:P6_OUTROOT','stats input dir not under results/CURRENT_PROGRAM_R2');
    T=readtable(fullfile(src,'persample_v2.csv'));
    if compare_old
        OldS=readtable(fullfile(root,'results','V599_UAMP5_V2','stats_v2_per_snr.csv'));
        OldO=readtable(fullfile(root,'results','V599_UAMP5_V2','stats_v2_overall.csv'));
    end
    arms=cellstr(string(P.arms(:)));
    % Frozen protocol keys -> CURRENT arm keys (arm 1 renamed to GMD_GAMP_SBL in
    % the GAMP revision). The protocol asset stays read-only; the mapping lives in
    % config/arm_identity_v2r1.m and is gated by r2_preflight P3.
    proto_arms=reshape(arms,1,[]);
    arms=arm_identity_v2r1('current_of_protocol',arms);
    assert(numel(unique(arms))==numel(arms) && isequal( ...
            sort(arms),sort(arm_identity_v2r1('current_keys'))), ...
        'U5G3:ARMID','protocol arm keys do not map onto the current arm keys');
    fprintf('ARMKEYS protocol->current: %s\n',strjoin(cellfun(@(a,b) ...
        sprintf('%s=>%s',a,b),proto_arms,arms,'UniformOutput',false),', '));
    seeds=P.chan_seeds(:); snrs=P.model.snrs(:);
    nC=numel(seeds); nS=numel(snrs); nA=numel(arms);
    B=P.bootstrap.B; bg=find(strcmp(arms,'BG_MRF'));
    assert(nC==300 && nS==7 && nA==5 && B==5000 && numel(bg)==1, ...
        'U5R1:DIM','Unexpected frozen protocol shape');
    assert(height(T)==nC*nS*nA && all(isfinite(T.NMSE_linear)) && ...
        all(T.NMSE_linear>0),'U5R1:RAW','Missing/nonpositive raw NMSE');
    NMSE=nan(nC,nS,nA);
    for a=1:nA
        for s=1:nS
            sel=strcmp(T.arm,arms{a}) & T.snrp_dB==snrs(s);
            assert(nnz(sel)==nC,'U5R1:COVERAGE','Missing cells');
            [got,ord]=sort(T.chan_seed(sel));
            assert(isequal(got,seeds),'U5R1:SEEDS','Seed coverage/uniqueness');
            values=T.NMSE_linear(sel);
            NMSE(:,s,a)=values(ord);
        end
    end
    pointA=squeeze(mean(10*log10(NMSE),1));
    pointB=squeeze(10*log10(mean(NMSE,1)));
    ovA=squeeze(mean(10*log10(NMSE),[1 2]));
    ovB=zeros(nA,1);
    for a=1:nA, ovB(a)=10*log10(mean(NMSE(:,:,a),'all')); end
    if compare_old
        point_dev=0;
        for a=1:nA
            for s=1:nS
                r=strcmp(OldS.arm,arms{a}) & OldS.snrp_dB==snrs(s);
                assert(nnz(r)==1,'U5R1:OLD_KEYS');
                point_dev=max([point_dev,abs(pointA(s,a)-OldS.a_dB(r)), ...
                    abs(pointB(s,a)-OldS.b_dB(r))]);
            end
            r=strcmp(OldO.arm,arms{a});
            point_dev=max([point_dev,abs(ovA(a)-OldO.a_overall(r)), ...
                abs(ovB(a)-OldO.b_overall(r))]);
        end
        assert(point_dev<=1e-9,'U5R1:POINTS','Frozen points changed');
        fprintf('POINTS max CSV deviation %.3g dB (tol 1e-9)\n',point_dev);
    else
        fprintf('POINTS old-CSV comparison SKIPPED (compare_old=0)\n');
    end
    assert(min(pointB(:)-pointA(:))>=-1e-10 && ...
        min(ovB(:)-ovA(:))>=-1e-10,'U5R1:JENSEN');

    % Exact pre-registered index. One row = one 300-channel replicate.
    rng(P.bootstrap.seed,'twister');
    IDX=randi([1 nC],B,nC);
    assert(isequal(size(IDX),[5000 300]) && ...
        all(IDX(:)>=1 & IDX(:)<=300),'U5R1:INDEX');
    save('-v7',fullfile(dst,'bootstrap_idx_v2r1.mat'),'IDX');
    RA=zeros(B,nS,nA); RB=zeros(B,nS,nA);
    OA=zeros(B,nA); OB=zeros(B,nA);
    for a=1:nA
        for s=1:nS
            x=NMSE(:,s,a); x=x(IDX);  % single-subscript: preserves B x nC
            assert(isequal(size(x),[B nC]),'U5R1:INDEX_SHAPE');
            RA(:,s,a)=mean(10*log10(x),2);
            RB(:,s,a)=10*log10(mean(x,2));
        end
        x=NMSE(:,:,a);
        x=x(IDX(:),:);                 % explicitly flatten channel indices
        assert(isequal(size(x),[B*nC nS]),'U5R1:FLAT_SHAPE');
        x=reshape(x,B,nC,nS);         % restore 5000 replicates x 300 x 7
        OA(:,a)=mean(10*log10(x),[2 3]);
        OB(:,a)=10*log10(mean(x,[2 3]));
    end
    % Independent direct-subset check: dimensions and within-replicate order.
    for b=[1 2500 5000]
        for a=1:nA
            sample=NMSE(IDX(b,:),:,a);
            assert(abs(OA(b,a)-mean(10*log10(sample),'all'))<=1e-12 && ...
                abs(OB(b,a)-10*log10(mean(sample,'all')))<=1e-12, ...
                'U5R1:REPLICATE','Incorrect bootstrap grouping');
        end
    end
    fprintf('REPLICATE_SHAPE B=%d, channels=%d, SNR=%d: PASS\n',B,nC,nS);

    Cper=cell(nS*nA,14); k=0;
    for a=1:nA
        for s=1:nS
            k=k+1;
            cA=prctile(RA(:,s,a),[2.5 97.5]);
            cB=prctile(RB(:,s,a),[2.5 97.5]);
            if a==bg
                ga=[NaN NaN NaN]; gb=ga;
            else
                ga=[pointA(s,a)-pointA(s,bg), ...
                    prctile(RA(:,s,a)-RA(:,s,bg),[2.5 97.5])];
                gb=[pointB(s,a)-pointB(s,bg), ...
                    prctile(RB(:,s,a)-RB(:,s,bg),[2.5 97.5])];
            end
            Cper(k,:)={arms{a},snrs(s),pointA(s,a),cA(1),cA(2), ...
                pointB(s,a),cB(1),cB(2),ga(1),ga(2),ga(3),gb(1),gb(2),gb(3)};
        end
    end
    S=cell2table(Cper,'VariableNames',{'arm','snrp_dB','a_dB', ...
        'a_ci_lo','a_ci_hi','b_dB','b_ci_lo','b_ci_hi', ...
        'gain_a','gain_a_lo','gain_a_hi','gain_b','gain_b_lo','gain_b_hi'});
    writetable(S,fullfile(dst,'stats_v2r1_per_snr.csv'));
    Cover=cell(nA,13);
    for a=1:nA
        cA=prctile(OA(:,a),[2.5 97.5]);
        cB=prctile(OB(:,a),[2.5 97.5]);
        if a==bg
            ga=[0 0 0]; gb=ga;
        else
            ga=[ovA(a)-ovA(bg),prctile(OA(:,a)-OA(:,bg),[2.5 97.5])];
            gb=[ovB(a)-ovB(bg),prctile(OB(:,a)-OB(:,bg),[2.5 97.5])];
        end
        Cover(a,:)={arms{a},ovA(a),cA(1),cA(2),ovB(a),cB(1),cB(2), ...
            ga(1),ga(2),ga(3),gb(1),gb(2),gb(3)};
    end
    O=cell2table(Cover,'VariableNames',{'arm','a_overall','a_ci_lo', ...
        'a_ci_hi','b_overall','b_ci_lo','b_ci_hi', ...
        'gain_a','gain_a_lo','gain_a_hi','gain_b','gain_b_lo','gain_b_hi'});
    writetable(O,fullfile(dst,'stats_v2r1_overall.csv'));
    if compare_old
        D=table(string(arms(:)),OldO.gain_a_lo,O.gain_a_lo, ...
            OldO.gain_b_lo,O.gain_b_lo, ...
            'VariableNames',{'arm','old_gain_a_lo','new_gain_a_lo', ...
            'old_gain_b_lo','new_gain_b_lo'});
        writetable(D,fullfile(dst,'old_new_ci_v2r1.csv'));
    end
    fprintf('OVERALL gain=arm-BG+MRF; positive means worse\n');
    for a=1:nA
        fprintf('%s a=%+.5f [%+.5f,%+.5f] b=%+.5f [%+.5f,%+.5f]\n', ...
            arms{a},O.gain_a(a),O.gain_a_lo(a),O.gain_a_hi(a), ...
            O.gain_b(a),O.gain_b_lo(a),O.gain_b_hi(a));
    end
    fprintf('=== V599_V2R1_STATS_PASS ===\n');
catch err
    diary('off');
    rethrow(err);
end
diary('off');
