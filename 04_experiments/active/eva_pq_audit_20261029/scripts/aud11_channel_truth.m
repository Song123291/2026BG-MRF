function out = aud11_channel_truth()
% AUD11_CHANNEL_TRUTH -- decisive checks on the channel figures.
%
%  Q1  is the DD dim2 (Doppler) column index the same ladder as the frame-DFT
%      bin k used by ep5_truth / ep5_dict?  (offset? sign?)
%  Q2  what does the CHANNEL (not the modulator) do to a unit DD cell?
%  Q3  single-path control: does a (tau, nu) path land on the expected DD cell?
%  Q4  column profile of the received |Y_clean|^2 -- how wide is the tail?
%  Q5  the truth's Doppler spread over the FULL frame DFT (not the candidate
%      grid), averaged over the DEV channels.
%  Q6  where does the received energy sit relative to the candidate window?
% 2026-11-02
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(fullfile(root,'src'));
C = ep5_config(); geom = ep5_geom(C);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);
ns  = C.ns; n = (0:ns-1).';

fprintf('=== Q0  sizes ===\n');
L1 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
fprintf('  FIR taps nf = %d  (candidate lags 0..%d)\n', size(L1.coeff,2), geom.L_grid-1);
h1 = ep5_truth(L1.pathGains, L1.coeff, geom.cand_k, ns);
fprintf('  numel(h_true) = %d   Q = %d   (must be equal)\n', numel(h1), geom.Q);

fprintf('\n=== Q1  DD dim2 column vs frame-DFT bin k ===\n');
for k = [-4 -1 1 4]
    b = tx .* exp(1i*2*pi*k*n/ns);
    Y = ep5_otfs_rx(b, C);
    colp = sum(abs(Y).^2, 1);            % power per Doppler column
    [~, cc] = max(colp);
    cen = sum((1:C.M).*colp)/sum(colp);  % power centroid
    fprintf('  k = %+d  ->  peak column %d,  centroid %.2f   (band centre = 128, shift = %.2f)\n', ...
        k, cc, cen, cen - 128);
end

fprintf('\n=== Q2  the CHANNEL response to a unit DD cell (the real DD template) ===\n');
Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
txc = ep5_otfs_tx(Xc, C);
Yc = abs(ep5_otfs_rx(L1.chan(txc), C));   % L1.chan is the seeded RayleighChannel
fprintf('  with the EVA channel: peak at (row %d, col %d), max |Y| = %.4f\n', ...
    ind2sub([C.N C.M], find(Yc==max(Yc(:)))), max(Yc(:)));
tot = sum(sum(Yc.^2));
fprintf('  energy inside the candidate window (rows 1..25, cols 121..136): %.2f %%\n', ...
    100*sum(sum(Yc(1:25,121:136).^2))/tot);
fprintf('  energy inside the OBSERVED band (cols 124..132): %.2f %%\n', ...
    100*sum(sum(Yc(:,geom.pilot_cols).^2))/tot);

fprintf('\n=== Q3  single-path control (tau samples, nu Hz) ===\n');
for p = 1:3
    tau = round(C.path_delay_ns(p)*1e-9*C.Fs);
    nu  = 0;                              % static: isolate the delay axis
    ch1 = comm.RayleighChannel('SampleRate',C.Fs, ...
        'PathDelays', tau/C.Fs, 'AveragePathGains', 0, 'NormalizePathGains', false, ...
        'MaximumDopplerShift', 0, 'DopplerSpectrum', doppler('Jakes'), ...
        'PathGainsOutputPort', true, 'RandomStream','mt19937ar with seed', 'Seed', C.dev_chan_seeds(1));
    y1 = ch1(txc);
    Y1 = abs(ep5_otfs_rx(y1, C));
    [rr, cc] = ind2sub([C.N C.M], find(Y1==max(Y1(:))));
    fprintf('  path %d: delay %5.1f ns = %.2f samples -> DD peak at (row %d, col %d)   [row-1 = %.2f]\n', ...
        p, C.path_delay_ns(p), tau, rr, cc, rr-1);
end

fprintf('\n=== Q4  the received |Y_clean|^2 column profile (one DEV channel) ===\n');
Y1 = abs(ep5_otfs_rx(L1.yPhys, C)); E = abs(Y1).^2;
colp = sum(E,1); db = 10*log10(colp/max(colp));
fprintf('  band 124..132 : ');
for c = 120:136, fprintf('%6.1f', db(c)); end
fprintf('  (dB, columns 120..136)\n');
fprintf('  beyond the band, the largest column is %.1f dB at column %d\n', ...
    max(db([1:123 133:256])), find(db==max(db([1:123 133:256])),1));
inb = geom.pilot_cols;
fprintf('  energy: band 124..132 = %.2f %%; 121..135 = %.2f %%; 121..136 = %.2f %%; outside 121..136 = %.2f %%\n', ...
    100*sum(colp(inb))/sum(colp), 100*sum(colp(121:135))/sum(colp), ...
    100*sum(colp(121:136))/sum(colp), 100*sum(colp([1:120 137:256]))/sum(colp));

fprintf('\n=== Q5  the truth Doppler spread over the FULL frame DFT (20 DEV channels) ===\n');
nCh = 20; K = -40:40; acc = zeros(numel(K),1); acc3 = 0; acc8 = 0; accT = 0;
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    G = fft(Li.pathGains*Li.coeff, [], 1)/ns;
    p_all = sum(abs(G).^2, 2);
    acc = acc + p_all(mod(K,ns)+1);
    acc3 = acc3 + sum(p_all(mod(-3:3,ns)+1));
    acc8 = acc8 + sum(p_all(mod(-8:8,ns)+1));
    accT = accT + sum(p_all);
end
fprintf('  inside |k| <= 3  : %.2f %% of the FULL frame-DFT channel energy\n', 100*acc3/accT);
fprintf('  inside |k| <= 8  : %.2f %%   (the candidate window)\n', 100*acc8/accT);
fprintf('  OUTSIDE |k| <= 8 : %.2f %%   <- this is the model-closure residual\n', 100*(1-acc8/accT));

fprintf('\n=== Q6  where the received energy sits vs the candidate window ===\n');
fprintf('  rows 1..25 (candidate lags), cols 121..136: %.2f %% of the received energy\n', ...
    100*sum(sum(E(1:25,121:136)))/sum(E(:)));
fprintf('  rows 1..25, all columns                    : %.2f %%\n', ...
    100*sum(sum(E(1:25,:)))/sum(E(:)));
fprintf('  rows 1..10 (the real EVA delay span)        : %.2f %%\n', ...
    100*sum(sum(E(1:10,:)))/sum(E(:)));
end
