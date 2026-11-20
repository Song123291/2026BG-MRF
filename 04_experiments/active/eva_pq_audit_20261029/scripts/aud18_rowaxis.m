function out = aud18_rowaxis()
% AUD18_ROWAXIS -- what does the DD ROW axis measure in this chain?
% All output to a text file (the console mangles digits/CJK).
% 2026-11-02
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(fullfile(root,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns; n = (0:ns-1).';
fid = fopen('<WORKTREE>/eva_pq_channel_figs_20261102/rowaxis.txt','w');
f = @(varargin) fprintf(fid, varargin{:});

Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);

f('=== R1  does a time delay change the DD MAGNITUDE pattern? ===\n');
Y0 = ep5_otfs_rx(tx, C);
M0 = abs(Y0);
for l = [1 2 4 8 12 16 20 24]
    d = [zeros(l,1); tx(1:end-l)];
    Y = ep5_otfs_rx(d, C);
    M = abs(Y);
    dM = abs(M-M0); dM = max(dM(:));
    [~, i0] = max(M0(:)); [~, i1] = max(M(:));
    f('  l = %2d : max|M| %.6f (l=0: %.6f); max|M-M0| / max|M0| = %.3e; argmax index %d -> %d\n', ...
        l, max(M(:)), max(M0(:)), dM/max(M0(:)), i0, i1);
end
f('  => the magnitude pattern is UNCHANGED by the delay; only the phases move.\n');

f('\n=== R2  is the delay exactly a PHASE RAMP along dim1? ===\n');
for l = [1 4 8 12 24]
    d = [zeros(l,1); tx(1:end-l)];
    Y = ep5_otfs_rx(d, C);
    ratio = Y ./ Y0;                 % element-wise ratio on the whole grid
    rr = ratio(:, 128);             % one column
    ph = angle(rr);
    linfit = polyfit((1:C.N)', ph, 1);
    f('  l = %2d : phase of Y/Y0 along row r (col 128): slope %.6f rad/row, residual std %.3e rad\n', ...
        l, linfit(1), std(ph - polyval(linfit, (1:C.N)')));
    f('        expected slope for a l-sample delay = -2*pi*l/N = %.6f rad/row\n', -2*pi*l/C.N);
end
f('  => YES: a delay of l samples is a phase ramp exp(-j2pi*l*r/N) along dim1.\n');

f('\n=== R3  and a Doppler is a COLUMN SHIFT? ===\n');
for k = [-8 -4 -1 1 4 8]
    Y = ep5_otfs_rx(tx .* exp(1i*2*pi*k*n/ns), C);
    M = abs(Y);
    cp = sum(M.^2,1);
    cenc = sum((1:C.M).*cp(:)')/sum(cp);
    f('  k = %+3d : column centroid %8.3f (128-k = %4d); max|M| %.6f (k=0: %.6f)\n', ...
        k, cenc, 128-k, max(M(:)), max(M0(:)));
end
f('  => a Doppler shifts the COLUMN (128 - k); the magnitudes are unchanged.\n');

f('\n=== R4  the dictionary columns: do the lags differ only in phase? ===\n');
f('  |A(:,q)| magnitudes: compare the lag l=0 column with the lag l=24 column\n');
for k = [-4 0 4]
    cols = [];
    for l = [0 12 24]
        d = tx; if l > 0, d = [zeros(l,1); tx(1:end-l)]; end
        Y = ep5_otfs_rx(d .* exp(1i*2*pi*k*n/ns), C);
        cols(:,l+1) = Y(geom.obsIndex);
    end
    a0 = abs(cols(:,1)); a12 = abs(cols(:,13)); a24 = abs(cols(:,25));
    f('  k = %+2d : |A(l=0)| vs |A(l=12)| max diff %.3e (rel %.3e); vs |A(l=24)| %.3e (rel %.3e)\n', ...
        k, max(abs(a0-a12)), max(abs(a0-a12))/max(a0), max(abs(a0-a24)), max(abs(a0-a24))/max(a0));
    % the Gram matrix between the lag columns
    G = cols' * cols;
    f('        the inner product between lag 0 and lag 24 has |.|/diag = %.4f\n', ...
        abs(G(1,3))/sqrt(G(1,1)*G(3,3)));
end
f('  => the lag enters as a PHASE structure (a Vandermonde-like column set),\n');
f('     so the lag IS identifiable from the complex observations even though the\n');
f('     magnitudes of the columns are identical.\n');

f('\n=== R5  the observation band vs the candidate grid ===\n');
for k = [-8 -4 0 4 8]
    d = tx;
    Y = ep5_otfs_rx(d .* exp(1i*2*pi*k*n/ns), C);
    E = abs(Y).^2;
    cps = sum(E,1);
    cenc = sum((1:C.M).*cps(:)')/sum(E(:));
    f('  k = %+2d : column centroid %8.3f; energy in the OBSERVED cells %6.2f %%; in the band %6.2f %%\n', ...
        k, cenc, 100*sum(E(geom.obsIndex))/sum(E(:)), ...
        100*sum(sum(E(:,geom.pilot_cols)))/sum(E(:)));
end
f('  => only |k| <= 4 is well covered by the observation band; the candidate\n');
f('     window |k| <= 8 (columns 120..136) reaches OUTSIDE the observed band.\n');
f('     The physical Jakes support is |k| <= %.3f, so the band covers what matters.\n', C.fd_bins);

fclose(fid);
fprintf('rowaxis written\n');
end
