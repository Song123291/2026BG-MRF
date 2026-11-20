function out = aud15_evidence()
% AUD15_EVIDENCE -- write the channel-figure evidence to a TEXT FILE.
% (The Windows console mangles digits and CJK, so nothing is judged from
%  the console output; the file is the record.)
% 2026-11-02
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(fullfile(root,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns; n = (0:ns-1).';
fid = fopen('<WORKTREE>/eva_pq_channel_figs_20261102/evidence.txt','w');
f = @(varargin) fprintf(fid, varargin{:});

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
L1  = ep5_link(C, Xdd, C.dev_chan_seeds(1));

Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);

f('=== E1  DD-Doppler column l vs the frame-DFT Doppler bin k ===\n');
for k = [-8 -4 -1 1 4 8]
    Y = ep5_otfs_rx(txc .* exp(1i*2*pi*k*n/ns), C);
    cp = sum(abs(Y).^2,1);
    cen = sum((1:C.M).*cp)/sum(cp);
    f('  k = %+3d  ->  column centroid %9.4f   (128-k = %4d, err %+0.5f)\n', ...
        k, cen, 128-k, cen-(128-k));
end
f('  => k = 128 - l ; one column = %.4f Hz ; candidate window |k|<=8 = columns 120..136\n', C.dnu_bin);
f('  => the pilot band is columns %s, i.e. bins k = +4 .. -4\n', mat2str(geom.pilot_cols));

f('\n=== E2  a single path: where does the delay / the Doppler land? ===\n');
f('  (the DD cell was injected at row 64, col 128)\n');
for tau = [0 1 2 4 8 12]
    ch1 = comm.RayleighChannel('SampleRate',C.Fs, ...
        'PathDelays', tau/C.Fs, 'AveragePathGains', 0, 'NormalizePathGains', true, ...
        'MaximumDopplerShift', 0, 'DopplerSpectrum', doppler('Jakes'), ...
        'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed', ...
        'Seed', C.dev_chan_seeds(1));
    Y1 = ep5_otfs_rx(ch1(txc), C);
    A  = abs(Y1);
    rp = sum(A.^2,2); cp = sum(A.^2,1);
    [rr, cc] = ind2sub([C.N C.M], find(A == max(A(:))));
    cenr = sum((1:C.N).*rp)/sum(rp);
    cenc = sum((1:C.M).*cp)/sum(cp);
    f('  delay %3d samples, no Doppler -> peak (row %3d, col %3d); row centroid %8.3f; col centroid %8.3f\n', ...
        tau, rr, cc, cenr, cenc);
end
f('  (a delay of tau samples must move the DD ROW by tau; a Doppler must move the COLUMN)\n');

f('\n=== E3  the channel energy over the FULL frame DFT (20 DEV channels) ===\n');
K = -40:40; nCh = 20; prof = zeros(numel(K),1); p3 = 0; p8 = 0; pT = 0;
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    G  = fft(Li.pathGains*Li.coeff, [], 1)/ns;
    pa = sum(abs(G).^2,2);
    prof = prof + pa(mod(K,ns)+1);
    p3 = p3 + sum(pa(mod(-3:3,ns)+1));
    p8 = p8 + sum(pa(mod(-8:8,ns)+1));
    pT = pT + sum(pa);
end
prof = prof/nCh;
e3 = 100*p3/pT; e8 = 100*p8/pT;
f('  |k| <= 3 (Jakes support)   : %.3f %% of the FULL frame-DFT energy\n', e3);
f('  |k| <= 8 (candidate grid) : %.3f %%\n', e8);
f('  outside |k| <= 8           : %.3f %%  <- the model-closure residual\n', 100-e8);

f('\n=== E4  the received grid ===\n');
Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
Yp = abs(ep5_otfs_rx(tx, C));
E  = Y1.^2; colp = sum(E,1);
rp1 = sum(E,2); rp0 = sum(Yp.^2,2);
db1 = 10*log10(rp1/max(rp1)); db0 = 10*log10(rp0/max(rp0));
f('  |Y_clean| energy: band 124..132 = %.3f %%\n', 100*sum(colp(geom.pilot_cols))/sum(colp));
f('                  cols 121..135   = %.3f %%  (+-3 columns)\n', 100*sum(colp(121:135))/sum(colp));
f('                  cols 120..136   = %.3f %%  (+-8 columns = the candidate window)\n', 100*sum(colp(120:136))/sum(colp));
f('  row profile (dB, summed over the columns):\n');
f('    pilot only  (no channel): std = %.6f dB   (flat: the pilot fills all 128 rows equally)\n', std(db0));
f('    with the EVA channel   : std = %.6f dB\n', std(db1));
f('    correlation            : %.6f\n', corr(db0(:), db1(:)));
f('  => the vertical striping is created by the CHANNEL (the pilot alone is flat),\n');
f('     through the interference of the EVA path delays with the pilot random phases.\n');
f('  row profile of the received grid (dB), rows 1..32:\n    ');
for r = 1:32, f('%6.1f', db1(r)); end
f('\n  row profile of the received grid (dB), rows 97..128:\n    ');
for r = 97:128, f('%6.1f', db1(r)); end
f('\n');

f('\n=== E5  the DD template: modulator only vs with the channel ===\n');
Yc0 = ep5_otfs_rx(ep5_otfs_tx(Xc, C), C);
nAbove = sum(sum(Yc0 > max(Yc0(:))*1e-3));
[tc_r, tc_c] = ind2sub([C.N C.M], find(Yc0 == max(Yc0(:))));
f('  modulator only : %d of %d cells above -60 dB; peak at (row %d, col %d) => the IDENTITY\n', ...
    nAbove, C.N*C.M, tc_r, tc_c);
Yc  = abs(ep5_otfs_rx(L1.chan(txc), C));
tp = sum(Yc.^2,2); tq = sum(Yc.^2,1);
rspan = find(tp > max(tp)*1e-3); cspan = find(tq > max(tq)*1e-3);
f('  with the EVA channel: the response spans rows %d..%d and columns %d..%d (at -30 dB of the row/col peak)\n', ...
    rspan(1), rspan(end), cspan(1), cspan(end));
f('  column profile of the template (dB), columns 112..144:\n    ');
dct = 10*log10(tq/max(tq));
for c = 112:144, f('%6.1f', dct(c)); end
f('\n  row profile of the template (dB), rows 56..72:\n    ');
drt = 10*log10(tp/max(tp));
for r = 56:72, f('%6.1f', drt(r)); end
f('\n');

f('=== E6  the candidate-grid percentages re-derived on the FULL frame DFT ===\n');
f('  (the delivered channel_dd_structure figure used the candidate grid as the\n');
f('   denominator, which made "the |k|<=8 window keeps 100.00 %" a tautology)\n');
f('  |k|<=3 : %.3f %%   |k|<=8 : %.3f %%   outside : %.3f %%\n', e3, e8, 100-e8);

fclose(fid);
out = struct('e3',e3,'e8',e8,'nAbove',nAbove,'rspan',rspan,'cspan',cspan, ...
    'std_chan',std(db1),'std_pilot',std(db0),'corr',corr(db0(:),db1(:)), ...
    'prof_db',prof,'K',K,'colp',colp,'dct',dct,'drt',drt);
fprintf('evidence written to <WORKTREE>/eva_pq_channel_figs_20261102/evidence.txt\n');
end
