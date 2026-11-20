function out = aud10_check_figs()
% AUD10_CHECK_FIGS -- verify the CONTENT of the channel figures numerically.
%  - the DD template: is it really a single cell (the identity round trip)?
%  - the received grid: where is the energy, in which columns/rows?
%  - the axis orientation of the plotted arrays vs the DD axes.
% 2026-11-02
here = fileparts(mfilename('fullpath')); root = fileparts(here);
addpath(fullfile(root,'src'));
C = ep5_config(); geom = ep5_geom(C);
Xdd = ep5_pilot_band(C, C.pilot_seed, geom.pilot_band);
tx  = ep5_otfs_tx(Xdd, C);

% ---- the DD template
Xc = complex(zeros(C.N,C.M)); Xc(64,128) = 1;
Yc = ep5_otfs_rx(ep5_otfs_tx(Xc,C), C);
[mx, imx] = max(abs(Yc(:))); [pr, pc] = ind2sub([C.N C.M], imx);
fprintf('TEMPLATE: |Yc|max = %.6f at (delay row %d, Doppler col %d)\n', mx, pr, pc);
fprintf('  |Yc(64,128)| = %.6f  (the injected cell)   ratio to max = %.3e\n', ...
    abs(Yc(64,128)), abs(Yc(64,128))/mx);
fprintf('  cells above -60 dB (rel): %d of %d\n', sum(abs(Yc(:)) > mx*1e-3), numel(Yc));
fprintf('  energy in the 9 pilot columns: %.4f %%\n', ...
    100*sum(sum(abs(Yc(:,geom.pilot_cols)).^2))/sum(sum(abs(Yc).^2)));

% ---- one physical channel
L1 = ep5_link(C, Xdd, C.dev_chan_seeds(1));
Y1 = abs(ep5_otfs_rx(L1.yPhys, C));
E = abs(Y1).^2;
fprintf('\nRECEIVED (one DEV channel): total power %.4e\n', sum(E(:)));
fprintf('  energy in the 9 pilot columns : %.2f %%\n', 100*sum(sum(E(:,geom.pilot_cols)))/sum(E(:)));
inb = false(1,C.M); inb(geom.pilot_cols) = true;
fprintf('  energy in rows 1..10 (the EVA delay span, 9.64 samples): %.2f %%\n', ...
    100*sum(sum(E(1:10,:)))/sum(E(:)));
[mx, imx] = max(Y1(:)); [pr, pc] = ind2sub([C.N C.M], imx);
fprintf('  peak |Y| at (delay row %d, Doppler col %d)\n', pr, pc);
% the column profile: how wide is the Doppler spread?
colp = sum(E,1);
[~, ordc] = sort(colp, 'descend');
fprintf('  top-8 Doppler columns by energy: %s\n', mat2str(sort(ordc(1:8))));
fprintf('  columns beyond +-10 of the band carrying > -40 dB of the peak: %d\n', ...
    sum(colp > max(colp)*1e-4 & ~(abs((1:C.M)-128) <= 10)));

% ---- the average over the DEV channels
nCh = 20; Ys = zeros(C.N,C.M);
for i = 1:nCh
    Li = ep5_link(C, Xdd, C.dev_chan_seeds(i));
    Ys = Ys + abs(ep5_otfs_rx(Li.yPhys, C)).^2;
end
fprintf('\nAVERAGE over %d DEV channels:\n', nCh);
fprintf('  energy in the 9 pilot columns : %.2f %%\n', 100*sum(sum(Ys(:,geom.pilot_cols)))/sum(Ys(:)));
fprintf('  energy in rows 1..10          : %.2f %%\n', 100*sum(sum(Ys(1:10,:)))/sum(Ys(:)));
[~, imx] = max(Ys(:)); [pr, pc] = ind2sub([C.N C.M], imx);
fprintf('  peak at (delay row %d, Doppler col %d)\n', pr, pc);

% ---- the truth expansion: the fraction inside |k| <= 3
g = L1.pathGains * L1.coeff; G = fft(g,[],1)/C.ns;
tot = sum(sum(abs(G).^2));
for R = [3 8]
    s = 0;
    for a = 1:geom.K_grid
        if abs(geom.cand_k(a)) <= R
            s = s + sum(abs(G(mod(geom.cand_k(a),C.ns)+1,:)).^2);
        end
    end
    fprintf('  the truth expansion inside |k| <= %d : %.2f %% (of the full frame DFT)\n', R, 100*s/tot);
end
end
