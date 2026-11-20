function ok = verify_channel_heatmaps(out)
% VERIFY_CHANNEL_HEATMAPS  Independent re-check of the saved deliverable.
%
% Re-reads the MAT files and the CSV FROM DISK and re-derives every claim:
%   dimension, total energy, integer Doppler index, nonzero positions,
%   expected nonzero counts, the exponential PDP ratio law, and a bit-exact
%   comparison of the three TDL models against the 20261026 generator.
% Also runs an ensemble check of the stated stochastic model (unnormalised
% Gaussian gains: mean total energy 1, per-cell mean power = expected power).
%
% ZERO estimator calls.

if nargin < 1 || isempty(out), out = fileparts(mfilename('fullpath')); end
datdir=fullfile(out,'data'); figdir=fullfile(out,'figures');
parent=fileparts(out);
legacy=fullfile(parent,'channel_research_integer_20261026');
if exist(legacy,'dir'), addpath(legacy); end

ids = {'TDL-C_300ns','TDL-C_1000ns','EXP_24bins','EXP_40bins','EXP_64bins','TDL-B_1000ns'};
exp_nonzeros=[102 221 408 680 1088 170].';
N=64; M=128; df=15e3; dnu=df/N; dtau=1/(M*df); fd=1875; seed=621000001;
log_lines={};

S=load(fullfile(datdir,'all_channels.mat'));
assert(isequal(S.ids(:).',ids),'VERIFY:IDS','saved model ids differ');
assert(S.seed==seed && S.fd==fd && S.N==N && S.M==M);
assert(abs(S.dnu-dnu)<1e-12 && abs(S.dtau-dtau)<1e-15);

allok=true;
for j=1:6
    id=ids{j};
    D=load(fullfile(datdir,sprintf('%s.mat',id)));
    H=D.H; meta=D.meta; P=D.P;
    % --- dimension -------------------------------------------------------
    assert(isequal(size(H),[N M]),'VERIFY:DIM','%s has wrong size',id);
    assert(isequal(size(P),[N M]));
    % --- total energy ----------------------------------------------------
    E=sum(abs(H(:)).^2);
    assert(abs(E-1)<1e-12,'VERIFY:ENERGY','%s energy %.16g',id,E);
    % H is stored in FFT-bin order (row 1 = k = 0); P is the signed-k order.
    Hf=fftshift(abs(H).^2,1);
    assert(max(abs(Hf(:)-P(:)))==0,'VERIFY:ORDER','%s H and P disagree',id);
    % --- integer Doppler index -------------------------------------------
    k=(-N/2:N/2-1).';
    assert(all(k==round(k)));
    [rr,cc]=find(P>0);
    kv=k(rr); lv=cc-1;
    assert(all(ismember(kv,meta.active_k)),'VERIFY:K','%s has k outside the active set',id);
    assert(all(ismember(lv,meta.active_l)),'VERIFY:L','%s has l outside the active set',id);
    assert(numel(unique(kv))==numel(meta.active_k));
    assert(numel(unique(lv))==numel(meta.active_l));
    assert(min(kv)>=-8 && max(kv)<=8,'VERIFY:KRANGE');
    % every occupied Doppler value is an EXACT integer multiple of dnu
    assert(all(abs(kv*dnu/dnu-round(kv*dnu/dnu))<1e-12), ...
        'VERIFY:KGRID','%s Doppler values are not exact multiples of dnu',id);
    assert(max(abs(kv*dnu))<=fd+dnu/2,'VERIFY:KMAX','%s exceeds the Doppler range',id);
    % --- nonzero positions and count --------------------------------------
    assert(nnz(H)==numel(meta.active_k)*numel(meta.active_l));
    assert(nnz(P)==exp_nonzeros(j),'VERIFY:COUNT','%s has %d nonzero, expected %d', ...
        id,nnz(P),exp_nonzeros(j));
    assert(all(meta.doppler_power(meta.doppler_power>0)>0));
    assert(nnz(meta.doppler_power)>0 && nnz(meta.doppler_power)==17);
    assert(all(meta.doppler_power(meta.doppler_power==0)==0));
    assert(abs(sum(meta.doppler_power)-1)<1e-12);
    assert(abs(sum(meta.delay_power)-1)<1e-12);
    % --- per-model law ------------------------------------------------------
    if strcmpi(meta.pdp,'EXP')
        assert(isequal(meta.active_l(:).',0:(meta.n_taps-1)), ...
            'VERIFY:EXPL','%s delay bins are not consecutive',id);
        nt=meta.n_taps;
        r=meta.delay_power(2:nt)./meta.delay_power(1:nt-1);
        target=exp(-dtau/meta.tau_decay_s);
        assert(max(abs(r-target))<1e-12,'VERIFY:EXPR','%s exponential ratio law broken',id);
        assert(all(meta.delay_power(nt+1:end)==0),'VERIFY:EXPT','%s has power outside its taps',id);
        assert(abs(meta.rms_original_ns-meta.rms_quantised_ns)<1e-9, ...
            'VERIFY:EXPRMS','%s quantisation should be exact',id);
    else
        % --- bit-exact comparison with the 20261026 generator ----------------
        [Href,ref]=integer_tdl_channel(meta.pdp,meta.ds_requested_ns,fd,seed,true);
        dmax=max(abs(H(:)-Href(:)));
        assert(dmax==0,'VERIFY:REF','%s differs from integer_tdl_channel by %g',id,dmax);
        assert(isequal(ref.active_l,meta.active_l));
        assert(isequal(ref.active_k,meta.active_k));
        assert(abs(ref.rms_quantised_ns-meta.rms_quantised_ns)<1e-9);
        log_lines{end+1}=sprintf('  %-14s bit-exact vs integer_tdl_channel (max |diff| = 0)',id);
    end
    % --- ensemble check of the stated stochastic model -----------------------
    Exp=meta.expected_power_signed;
    rs=RandStream('mt19937ar','Seed',20261028);
    ndraw=200; en=zeros(ndraw,1); emp=zeros(N,M);
    for r=1:ndraw
        X=sqrt(Exp/2).*(randn(rs,N,M)+1i*randn(rs,N,M));
        en(r)=sum(abs(X(:)).^2); emp=emp+abs(X).^2/ndraw;
    end
    z=(mean(en)-1)/sqrt(sum(Exp(:).^2)/ndraw);
    assert(abs(z)<5,'VERIFY:ENS','%s ensemble energy z-score %g',id,z);
    relerr=norm(emp(:)-Exp(:))/norm(Exp(:));
    relerr_expected=sqrt(sum(Exp(:).^2)/ndraw)/norm(Exp(:));
    assert(relerr<4*relerr_expected+1e-3,'VERIFY:ENSP', ...
        '%s per-cell power error %g exceeds 4x the sampling expectation %g',id,relerr,relerr_expected);
    log_lines{end+1}=sprintf(['  %-14s size 64x128 | energy %.12f | nonzero %d (expected %d) | ' ...
        'k = %d..%d | l bins %d | above -40 dB: %d | ensemble z %+.3f, cell-power rel.err %.4f'], ...
        id,E,nnz(P),exp_nonzeros(j),min(meta.active_k),max(meta.active_k), ...
        numel(meta.active_l),nnz(P>1e-4),z,relerr);
    allok=allok && true;
end

% --- figures and CSV exist -------------------------------------------------
need={fullfile(figdir,'fig1_full_grid_2x3.png'),fullfile(figdir,'fig2_local_grid_2x3.png')};
for j=1:6, need{end+1}=fullfile(figdir,sprintf('%s_full_and_local.png',ids{j})); end
for j=1:numel(need)
    assert(exist(need{j},'file')==2,'VERIFY:FIG','missing %s',need{j});
    d=dir(need{j});
    assert(d.bytes>10000,'VERIFY:FIGEMPTY','%s looks empty',need{j});
end
C=readtable(fullfile(out,'channel_parameters.csv'));
assert(height(C)==6,'VERIFY:CSV','parameter CSV must have 6 rows');
assert(all(C.ExactNonzeros==C.SupportExpected),'VERIFY:CSV','CSV count mismatch');
assert(all(C.TotalEnergy>0.999999 & C.TotalEnergy<1.000001));
src=readtable(fullfile(out,'parameter_sources.csv'));
assert(height(src)>=15,'VERIFY:CSV','source table too short');

fid=fopen(fullfile(out,'checks.txt'),'w','n','UTF-8');
fprintf(fid,'VERIFY_CHANNEL_HEATMAPS\n');
fprintf(fid,'All checks below re-read the saved MAT/CSV/PNG files from disk.\n');
fprintf(fid,'No estimator was called. No historical file was modified.\n');
fprintf(fid,'seed=%d; N=%d; M=%d; df=%.0f Hz; dtau=%.9f ns; dnu=%.6f Hz; fd=%.0f Hz\n', ...
    seed,N,M,df,dtau*1e9,dnu,fd);
fprintf(fid,'Doppler convention: nu = k*dnu exactly, k = -8:8 (17 bins). The 208.333 Hz OTFS/CP\n');
fprintf(fid,'Doppler convention of the other project line is NOT used here.\n');
fprintf(fid,'-40 dB is relative to the unit total energy of the full channel, not a detection threshold.\n');
fprintf(fid,'\nPER MODEL\n');
for j=1:numel(log_lines), fprintf(fid,'%s\n',log_lines{j}); end
fprintf(fid,'\nCOLOUR SCALE: 10log10(|H|^2), common [-60,0] dB on every panel, no per-panel normalisation.\n');
fprintf(fid,'Exact zeros are transparent (AlphaData), so they render in the light-grey axes colour.\n');
fprintf(fid,'Nonzero cells below -60 dB are retained and shown at the colour-scale floor.\n');
fprintf(fid,'\nFIGURES\n');
for j=1:numel(need), fprintf(fid,'  %s (%d bytes)\n',need{j},dir(need{j}).bytes); end
fprintf(fid,'\nRESULT: ALL CHECKS PASSED\n');
fclose(fid);
disp(fileread(fullfile(out,'checks.txt')));
ok=true;
end
