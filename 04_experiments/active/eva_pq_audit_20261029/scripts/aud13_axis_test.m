function out = aud13_axis_test()
% AUD13_AXIS_TEST -- what do the two DD axes actually MEASURE in this chain?
%
%  Test 1  a pure time delay of the TRANSMITTED waveform: does the DD row
%          index move?  (If yes, dim1 = delay axis; if no, dim1 = the
%          within-symbol sample/subcarrier axis and the delay appears only
%          as a phase ramp.)
%  Test 2  a pure Doppler shift: does the DD column index move, and by how
%          much relative to the frame-DFT bin k?
%  Test 3  the physical channel's DD response to a BROADBACBAND input
%          (the classic OTFS channel DD picture).
%  Test 4  the row-profile statistic for the pilot-only vs with-channel grid
%          (how much of the vertical striping is the pilot's own).
% 2026-11-02
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(fullfile(root,'src'));
C = ep5_config(); geom = ep5_geom(C);
ns = C.ns; n = (0:ns-1).';

Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);

fprintf('=== Test 1: a pure time delay of the transmitted waveform ===\n');
fprintf('  tau(samples)   peak(row,col)   row-profile centroid   |Y| unchanged?\n');
Y0 = ep5_otfs_rx(txc, C);
for tau = 0:8
    b = circshift(txc, tau);
    Y = ep5_otfs_rx(b, C);
    A = abs(Y); rp = sum(A.^2,2);
    cen = sum((1:C.N).*rp)/sum(rp);
    [rr, cc] = ind2sub([C.N C.M], find(A==max(A(:))));
    fprintf('  %8d       (%3d,%3d)          %8.2f              %s\n', ...
        tau, rr, cc, cen, ternary(norm(A-Y0)/norm(Y0) < 1e-9, 'YES', 'no'));
end

fprintf('\n=== Test 2: a pure Doppler shift vs the frame-DFT bin k ===\n');
for k = [-8 -4 -1 0 1 4 8]
    b = txc .* exp(1i*2*pi*k*n/ns);
    Y = ep5_otfs_rx(b, C);
    cp = sum(abs(Y).^2,1);
    cen = sum((1:C.M).*cp)/sum(cp);
    [rr, cc] = ind2sub([C.N C.M], find(abs(Y)==max(abs(Y(:))));
    fprintf('  k = %+3d  ->  peak col %3d,  centroid %7.2f  (128-k = %4d, err %+0.3f)\n', ...
        k, cc, cen, 128-k, cen-(128-k));
end

fprintf('\n=== Test 3: the physical channel, DD response to a BROADBACBAND input ===\n');
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
L1 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Yb = abs(ep5_otfs_rx(L1.yPhys, C));            % the real thing (pilot x channel)
rp = sum(Yb.^2,2); cpv = sum(Yb.^2,1);
fprintf('  with the EVA channel + pilot:\n');
fprintf('    row profile: rows 1..10 hold %.2f %%, rows 1..25 hold %.2f %%, peak row %d\n', ...
    100*sum(rp(1:10))/sum(rp), 100*sum(rp(1:25))/sum(rp), find(rp==max(rp),1));
fprintf('    col profile: band 124..132 holds %.2f %%, peak col %d\n', ...
    100*sum(cpv(geom.pilot_cols))/sum(cpv), find(cpv==max(cpv),1));
% the SAME pilot through the modulator only
Yp = abs(ep5_otfs_rx(tx, C));
rp0 = sum(Yp.^2,2);
fprintf('  pilot only (modulator round trip):\n');
fprintf('    row profile: rows 1..10 hold %.2f %%, rows 1..25 hold %.2f %%\n', ...
    100*sum(rp0(1:10))/sum(rp0), 100*sum(rp0(1:25))/sum(rp0));
fprintf('    -> the row profile is ALREADY flat without the channel => the rows do NOT\n');
fprintf('       display the EVA delay structure.\n');

fprintf('\n=== Test 4: how much of the vertical striping is the pilot itself? ===\n');
db1 = 10*log10(rp/max(rp)); db0 = 10*log10(rp0/max(rp0));
fprintf('  row-profile std (dB): pilot-only %.2f, with-channel %.2f\n', std(db0), std(db1));
fprintf('  correlation of the two row profiles: %.4f\n', corr(db0(:), db1(:)));
fprintf('  a random-phase pilot has a row profile that varies by ~%.1f dB; the EVA\n', std(db0));
fprintf('  delay span (9.64 samples) would give a clearly peaked first-10-row profile.\n');

fprintf('\n=== Test 5: does the channel smear the COLUMNS beyond the physical Doppler? ===\n');
dbc = 10*log10(cpv/max(cpv));
fprintf('  column profile (dB) at columns 118..138:\n    ');
for c = 118:138, fprintf('%6.1f', dbc(c)); end
fprintf('\n');
fprintf('  the Jakes support is +-%.3f bins = +-%.3f columns\n', C.fd_bins, C.fd_bins);
end

function s = ternary(c,a,b)
if c, s = a; else, s = b; end
end
