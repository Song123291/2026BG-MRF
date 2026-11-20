function out = aud16_mapping()
% AUD16_MAPPING -- the definitive (candidate k,l) -> DD-grid mapping.
% Writes to a text file (the console mangles digits).
% 2026-11-02
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(fullfile(root,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns; n = (0:ns-1).';
fid = fopen('<WORKTREE>/eva_pq_channel_figs_20261102/mapping.txt','w');
f = @(varargin) fprintf(fid, varargin{:});

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);

f('=== M1  a pure TIME DELAY of the transmitted waveform ===\n');
f('  the DD grid response of RX(delay_l(tx)); where does the energy land?\n');
for l = [0 1 2 4 8 12 16 20 24]
    d = tx; if l > 0, d = [zeros(l,1); tx(1:end-l)]; end
    Y = ep5_otfs_rx(d, C);
    E = abs(Y).^2;
    rp = sum(E,2); cp = sum(E,1);
    [rr, cc] = ind2sub([C.N C.M], find(E == max(E(:))));
    cenr = sum((1:C.N).*rp(:)')/sum(rp);
    cenc = sum((1:C.M).*cp(:)')/sum(cp);
    f('  lag l = %2d samples -> DD peak (row %3d, col %3d); row centroid %8.3f; col centroid %8.3f\n', ...
        l, rr, cc, cenr, cenc);
end
f('  (the pilot band is columns %s; the DD-Doppler centroid should stay at 128)\n', mat2str(geom.pilot_cols));

f('\n=== M2  a pure DOPPLER shift of the transmitted waveform ===\n');
f('  the DD grid response of RX(tx .* exp(j2pi k n/ns))\n');
for k = [-8 -4 -1 1 4 8]
    Y = ep5_otfs_rx(tx .* exp(1i*2*pi*k*n/ns), C);
    E = abs(Y).^2; cp = sum(E,1); rp = sum(E,2);
    cenc = sum((1:C.M).*cp(:)')/sum(cp);
    cenr = sum((1:C.N).*rp(:)')/sum(rp);
    [rr, cc] = ind2sub([C.N C.M], find(E == max(E(:))));
    f('  Doppler k = %+3d bins (%+8.2f Hz) -> DD peak (row %3d, col %3d); col centroid %8.3f (128-k = %4d)\n', ...
        k, k*C.dnu_bin, rr, cc, cenc, 128-k);
end

f('\n=== M3  the DICTIONARY column for a representative candidate (k,l) ===\n');
f('  A(:,q) = RX(delay_l(tx) .* exp(j2pi k n/ns)); where does it live in the DD grid?\n');
f('  (this is exactly what the estimators see; the observations are the pilot band)\n');
for kk = [-8 -4 0 4 8]
    for ll = [0 4 12 24]
        d = tx; if ll > 0, d = [zeros(ll,1); tx(1:end-ll)]; end
        Y = ep5_otfs_rx(d .* exp(1i*2*pi*kk*n/ns), C);
        E = abs(Y).^2;
        rp = sum(E,2); cp = sum(E,1);
        cenr = sum((1:C.N).*rp(:)')/sum(rp);
        cenc = sum((1:C.M).*cp(:)')/sum(cp);
        % how much of the column's energy falls inside the OBSERVED cells
        inObs = sum(E(geom.obsIndex))/sum(E(:));
        inBand = sum(sum(E(:,geom.pilot_cols)))/sum(E(:));
        f('  k = %+3d, l = %2d -> row centroid %8.3f, col centroid %8.3f; energy in the observed cells %6.2f %%; in the band %6.2f %%\n', ...
            kk, ll, cenr, cenc, 100*inObs, 100*inBand);
    end
end

f('\n=== M4  the same, for the FULL EVA channel (the physical truth) ===\n');
L1 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Y = abs(ep5_otfs_rx(L1.yPhys, C)).^2;
rp = sum(Y,2); cp = sum(Y,1);
f('  the received grid: row centroid %8.3f, col centroid %8.3f\n', ...
    sum((1:C.N).*rp(:)')/sum(rp), sum((1:C.M).*cp(:)')/sum(cp));
f('  energy in the observed cells: %.3f %% of the whole grid\n', 100*sum(Y(geom.obsIndex))/sum(Y(:)));

fclose(fid);
fprintf('mapping written to <WORKTREE>/eva_pq_channel_figs_20261102/mapping.txt\n');
end
