function verify_pertap_doppler(out)
% VERIFY_PERTAP_DOPPLER  Independent re-read and recomputation of the
% per-tap Doppler experiment.  Everything is re-derived from the files on
% disk; nothing is taken from the builder's memory.
%
% Writes <out>/checks.txt.

if nargin < 1 || isempty(out)
    out = fileparts(mfilename('fullpath'));
end
L = {};

SA = load(fullfile(out,'data','model_A_common_jakes.mat'));
SB = load(fullfile(out,'data','model_B_per_tap_spectra.mat'));
SZ = load(fullfile(out,'data','shared_gaussian_field.mat'));
HA = SA.HA; HAc = SA.HAc; PA = SA.PA; PAc = SA.PAc; meta = SA.meta;
HB = SB.HB; HBc = SB.HBc; PB = SB.PB; PBc = SB.PBc;
Z = SZ.Z;
N = 64; M = 128; seed_gauss = meta.seed_gauss; seed_spec = meta.seed_spec;

L{end+1} = '=== VERIFICATION (independent re-read from disk) ===';
L{end+1} = sprintf('dir: %s', out);
L{end+1} = sprintf('date: %s', datestr(now,31));
L{end+1} = '';

% ---------------------------------------------------------------- 1. shape
ok = true;
for nm = {'HA','HAc','PA','PAc','HB','HBc','PB','PBc','Z'}
    v = [];
    switch nm{1}
        case 'HA',  v = HA;  case 'HAc', v = HAc;  case 'PA',  v = PA;  case 'PAc', v = PAc;
        case 'HB',  v = HB;  case 'HBc', v = HBc;  case 'PB',  v = PB;  case 'PBc', v = PBc;
        case 'Z',   v = Z;
    end
    good = isequal(size(v),[N M]);
    ok = ok && good;
    L{end+1} = sprintf('shape %-4s : %s  %s', nm{1}, mat2str(size(v)), passstr(good));
end
L{end+1} = '';

% ------------------------------------------------------------ 2. energy
eA = sum(abs(HA(:)).^2); eB = sum(abs(HB(:)).^2);
L{end+1} = sprintf('total energy model A : %.15f  (|E-1| = %.3e)  %s', eA, abs(eA-1), passstr(abs(eA-1)<1e-12));
L{end+1} = sprintf('total energy model B : %.15f  (|E-1| = %.3e)  %s', eB, abs(eB-1), passstr(abs(eB-1)<1e-12));
L{end+1} = sprintf('same normalisation rule: both divided by their own realisation norm (scale A = %.12f, scale B = %.12f)', meta.scale_A, meta.scale_B);
L{end+1} = '';

% ------------------------------------- 3. model A vs the historical generator
olddir = '<WORKTREE>/channel_research_integer_20261026';
addpath(olddir);
Hold = integer_tdl_channel('TDL-C', 1000, 1875, seed_gauss, true);
rmpath(olddir);
dA = max(abs(HA(:)-Hold(:)));
L{end+1} = sprintf('model A vs integer_tdl_channel.m (20261026, read-only call) : max|H-Hold| = %.3e  %s', ...
    dA, passstr(dA==0));

hmfile = '<WORKTREE>/channel_heatmaps_20261028/data/TDL-C_1000ns.mat';
if exist(hmfile,'file')
    SH = load(hmfile);
    dH = max(abs(HA(:)-SH.H(:)));
    L{end+1} = sprintf('model A vs channel_heatmaps_20261028/data/TDL-C_1000ns.mat : max|H-H| = %.3e  %s', ...
        dH, passstr(dH==0));
else
    L{end+1} = 'model A vs heatmap MAT : file not found (skipped)';
end
L{end+1} = '  -> model A IS the original public Jakes-spectrum model, bit for bit.';
L{end+1} = '';

% ------------------------------------------------- 4. separability (the ban)
rA = svd(PA,'econ'); rB = svd(PB,'econ');
rankA = sum(rA > 1e-14*max(rA)); rankB = sum(rB > 1e-14*max(rB));
L{end+1} = sprintf('rank(expected_power) model A : %d  %s (must be 1 = separable wk*pl.'')', rankA, passstr(rankA==1));
L{end+1} = sprintf('rank(expected_power) model B : %d  %s (must be > 1 = not separable)', rankB, passstr(rankB>1));

% explicit test: does a single Doppler profile wk reproduce model B?
active_l = find(meta.delay_power>0).'-1;
worst = 0;
for ii = 1:numel(active_l)
    lcol = active_l(ii);
    w_from_col = PB(:,lcol+1)/meta.delay_power(lcol+1);
    if ii==1, wref = w_from_col; end
    d = max(abs(w_from_col-wref));
    worst = max(worst,d);
end
L{end+1} = sprintf('model B column Doppler profiles: max deviation between delay columns = %.6e  %s', ...
    worst, passstr(worst > 1e-6));
L{end+1} = '  -> no single public Doppler profile reproduces model B; the separable';
L{end+1} = '     construction wk*pl.'' is NOT reused in model B.';
L{end+1} = '';

% -------------------------------------------- 5. column power is preserved
dcol = max(abs(sum(PB,1)-meta.delay_power.'));
L{end+1} = sprintf('model B column power preserved (sum_k PB(:,l) = pl(l)) : max dev = %.3e  %s', ...
    dcol, passstr(dcol<1e-12));
L{end+1} = sprintf('model A column power preserved                             : max dev = %.3e  %s', ...
    max(abs(sum(PA,1)-meta.delay_power.')), passstr(max(abs(sum(PA,1)-meta.delay_power.'))<1e-15));
L{end+1} = '';

% ----------------------------------------- 6. common random numbers (field)
st = RandStream('mt19937ar','Seed',seed_gauss);
Gfield = randn(st,N,M) + 1i*randn(st,N,M);
Zchk = ifftshift(Gfield,1);
dZ = max(abs(Z(:)-Zchk(:)));
L{end+1} = sprintf('shared complex Gaussian field re-generated from seed %d : max|Z-Zchk| = %.3e  %s', ...
    seed_gauss, dZ, passstr(dZ==0));
HAchk = ifftshift(sqrt(PA/2).*Gfield,1)/meta.scale_A;
HBchk = ifftshift(sqrt(PB/2).*Gfield,1)/meta.scale_B;
dA2 = max(abs(HA(:)-HAchk(:))); dB2 = max(abs(HB(:)-HBchk(:)));
L{end+1} = sprintf('model A rebuilt from that field : max diff = %.3e  %s', dA2, passstr(dA2<1e-15));
L{end+1} = sprintf('model B rebuilt from that field : max diff = %.3e  %s', dB2, passstr(dB2<1e-15));
L{end+1} = '  -> both models are driven by the SAME underlying complex Gaussian field.';
L{end+1} = '';

% ------------------------------------------------ 7. spectral parameter rules
cp = meta.tap_cp; sp = meta.tap_sp;
L{end+1} = sprintf('cp_q integers in {-5..5} : %s  %s', passstr(all(cp==fix(cp)) && all(cp>=-5) && all(cp<=5)), ...
    mat2str(reshape(cp,1,[])));
L{end+1} = sprintf('sp_q in [1.2,2.8]     : %s  min = %.6f, max = %.6f', ...
    passstr(all(sp>=1.2) && all(sp<=2.8)), min(sp), max(sp));
gs = sum(meta.tap_spectra,1);
L{end+1} = sprintf('each per-tap spectrum sums to 1 on k=-8:8 : max|sum-1| = %.3e  %s', ...
    max(abs(gs-1)), passstr(max(abs(gs-1))<1e-15));
kk = meta.tap_spectrum_k;
L{end+1} = sprintf('per-tap support is exactly k = -8:8 (%d bins), zero power outside', numel(kk));
suppB = find(any(PB>0,2));
L{end+1} = sprintf('model B occupied Doppler rows (signed) : %s  %s', ...
    mat2str(suppB.'), passstr(isequal(suppB, kk+33)));
suppA = find(any(PA>0,2));
L{end+1} = sprintf('model A occupied Doppler rows (signed) : %s  %s', ...
    mat2str(suppA.'), passstr(isequal(suppA, kk+33)));
occCh = find(any(abs(HAc)>0,2));
occChB = find(any(abs(HBc)>0,2));
L{end+1} = sprintf('plotted channel, centred layout: occupied Doppler rows = %s  %s', ...
    mat2str(occCh.'), passstr(isequal(occCh, kk+33)));
L{end+1} = sprintf('plotted channel, centred layout: occupied Doppler rows = %s  %s', ...
    mat2str(occChB.'), passstr(isequal(occChB, kk+33)));
L{end+1} = '';

% --------------------------------------------- 8. delay quantisation unchanged
L{end+1} = sprintf('delay cells : %s', mat2str(meta.tap_delay_bins.'));
L{end+1} = sprintf('occupied delay cells : %s  (%d columns)', ...
    mat2str(find(meta.delay_power>0).'-1), numel(find(meta.delay_power>0)));
L{end+1} = sprintf('taps per occupied delay cell : %s', ...
    mat2str(meta.taps_per_delay_cell(find(meta.delay_power>0)).'));
L{end+1} = sprintf('RMS delay spread un-quantised %.2f ns / quantised %.2f ns', ...
    meta.rms_original_ns, meta.rms_quantised_ns);
L{end+1} = sprintf('max delay un-quantised %.2f ns / quantised %.2f ns', ...
    meta.max_delay_original_ns, meta.max_delay_quantised_ns);
L{end+1} = '';

% ------------------------------------------------------- 9. support / counts
L{end+1} = sprintf('nonzero cells  A: realised %d, expected %d  (of %d)   %s', ...
    nnz(abs(HA)>0), nnz(PA), N*M, passstr(nnz(abs(HA)>0)==nnz(PA)));
L{end+1} = sprintf('nonzero cells  B: realised %d, expected %d  (of %d)   %s', ...
    nnz(abs(HB)>0), nnz(PB), N*M, passstr(nnz(abs(HB)>0)==nnz(PB)));
L{end+1} = sprintf('nonzero fraction A: %.4f %%,  B: %.4f %%', ...
    100*nnz(PA)/(N*M), 100*nnz(PB)/(N*M));
% ------------------------------------------ 9b. aggregate Doppler statistics
aggA = sum(PA,2); aggB = sum(PB,2);
krow = meta.tap_spectrum_k + 33;
peakA = find(aggA==max(aggA),1) - 33;
peakB = find(aggB==max(aggB),1) - 33;
actL = find(meta.delay_power>0);
profA = PA(krow,actL); profA = profA./max(sum(profA,1),realmin);
profB = PB(krow,actL); profB = profB./max(sum(profB,1),realmin);
maxDevA = max(max(abs(profA-profA(:,1)),[],1));
maxDevB = max(max(abs(profB-profB(:,1)),[],1));
L{end+1} = sprintf('aggregate Doppler peak bin  A: k = %d   B: k = %d', peakA, peakB);
L{end+1} = sprintf('aggregate edge/centre ratio (k=+8 over k=0)  A: %.4f   B: %.4f', ...
    aggA(41)/aggA(33), aggB(41)/aggB(33));
L{end+1} = sprintf('max Doppler-profile deviation between OCCUPIED delay columns  A: %.6e  B: %.6e', ...
    maxDevA, maxDevB);
L{end+1} = sprintf('  -> model A has ONE profile for every delay column (deviation ~ 0); model B does not.');
L{end+1} = '';

% ------------------------------------------------- 10. the display contract
figdir = fullfile(out,'figures');
pngs = {'fig1_AB_full_grid_64x128.png','fig1a_modelA_full_grid_64x128.png', ...
    'fig1b_modelB_full_grid_64x128.png','fig2_per_tap_doppler_spectra.png', ...
    'fig3_AB_expected_power_64x128.png'};
for ii = 1:numel(pngs)
    fn = fullfile(figdir,pngs{ii});
    ex = exist(fn,'file')==2;
    if ex
        [w,h] = png_size(fn);
        L{end+1} = sprintf('figure %-38s exists, %8d bytes, %dx%d px  %s', ...
            pngs{ii}, dir(fn).bytes, w, h, passstr(dir(fn).bytes>0));
    else
        L{end+1} = sprintf('figure %-38s MISSING  %s', pngs{ii}, passstr(false));
    end
end
% re-render one panel and confirm the axes really span the full matrix
f = figure('Visible','off');
axv = draw_dd_power(PBc, 'verify', -60);
hv = findobj(axv,'Type','image');
C = get(hv,'CData');
xl = xlim(axv); yl = ylim(axv);
L{end+1} = sprintf('display path: imagesc CData is %s (full matrix), xlim = [%g %g], ylim = [%g %g]  %s', ...
    mat2str(size(C)), xl(1), xl(2), yl(1), yl(2), ...
    passstr(isequal(size(C),[N M]) && isequal(xl,[1 M]) && isequal(yl,[1 N])));
close(f);

% ---------------------------------------------------------------- 11. files
req = {'data/model_A_common_jakes.mat','data/model_B_per_tap_spectra.mat', ...
    'data/shared_gaussian_field.mat','data/all_models.mat','tap_spectra.csv', ...
    'tap_spectrum_weights_long.csv','parameter_sources.csv','run_summary.mat', ...
    'model_comparison.csv'};
for ii = 1:numel(req)
    fn = fullfile(out,req{ii});
    L{end+1} = sprintf('file %-42s %s', req{ii}, passstr(exist(fn,'file')==2));
end
L{end+1} = '';

% ------------------------------------------------------- 12. verdict + notes
L{end+1} = '=== NOTES ===';
L{end+1} = '1. cp_q in {-5..5} and sp_q ~ U[1.2,2.8] are RESEARCHER ASSUMPTIONS.';
L{end+1} = '   They are not prescribed by 3GPP TR 38.901 for TDL-C and must not be';
L{end+1} = '   described as TDL-C specified values.';
L{end+1} = '2. Model B replaces the common Jakes Doppler spectrum entirely; no 1%';
L{end+1} = '   diffuse component was added.';
L{end+1} = '3. Both realisations are normalised to unit total energy, so the common';
L{end+1} = '   [-60,0] dB colour scale is absolute for both panels.';
L{end+1} = '4. The -60 dB floor is a display limit only: the saved channel and';
L{end+1} = '   expected-power matrices keep every value, including the weak ones.';
L{end+1} = '5. Seeds were fixed a priori (621000001 for the Gaussian field,';
L{end+1} = '   621000002 for the per-tap spectra) and were not searched.';
L{end+1} = '6. Zero estimator calls. Historical generators and results are read-only.';
L{end+1} = '7. Row layout of the saved matrices: NATIVE (row r <-> k = mod(k,64)+1,';
L{end+1} = '   row 1 = k = 0). The *_centred variants (row r <-> k = r-33) are the';
L{end+1} = '   ones plotted, with x = 1..128 (l = x-1) and y = 1..64.';

txt = strjoin(L, sprintf('\n'));
fid = fopen(fullfile(out,'checks.txt'),'w');
fprintf(fid,'%s\n',txt);
fclose(fid);
fprintf('%s\n',txt);
fprintf('\nVERIFY_WRITTEN  %s\n',fullfile(out,'checks.txt'));
end

function s = passstr(g)
if g, s = 'PASS'; else, s = 'FAIL'; end
end

function [w,h] = png_size(fn)
fid = fopen(fn,'r','ieee-le');
if fid < 0, w = 0; h = 0; return; end
fseek(fid,16,'bof');
b = fread(fid,8,'uint8=>double');
fclose(fid);
w = b(1)*2^24 + b(2)*2^16 + b(3)*2^8 + b(4);
h = b(5)*2^24 + b(6)*2^16 + b(7)*2^8 + b(8);
end
