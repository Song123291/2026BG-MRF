function ep5_diag_basis(stage)
% EP5_DIAG_BASIS -- model-closure diagnostics for the EVA P<Q round.
%   stage 'c' : full energy map + joint (k,lag) truncation sweep at several
%                candidate observation blocks.
%
% SIGN CONVENTION (verified in scripts/ep5_dbg2.m):
%   allh = fft(g,[],1)/ns; fft index j carries signed frequency
%       k_signed(j+1) = mod(j + ns/2, ns) - ns/2
%
% OMISSION PART (exact):
%   allh_comp = allh with the RETAINED bins zeroed; g_omit = ifft(allh_comp*ns)
%   y_omit    = sum_lag g_omit[n,lag]*x[n-lag];  e = RX(y_omit)[obs]
%
% 2026-10-28
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
outdir = fullfile(here, '..', 'results');
if ~exist(outdir, 'dir'), mkdir(outdir); end
diary(fullfile(outdir, sprintf('diag_%s.log', stage))); diary on;
cleanup = onCleanup(@() diary('off'));

fprintf('=== ep5_diag_basis stage %s ===\n', stage);
pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));
seeds = C.dev_chan_seeds(1:8); nseeds = numel(seeds);

Ea = zeros(C.N,1); Em = zeros(1,C.M); Etot = 0;
for ii = 1:nseeds
    L = ep5_link(C, Xdd, seeds(ii));
    E = abs(L.Ydd).^2;
    Ea = Ea + sum(E,2); Em = Em + sum(E,1); Etot = Etot + sum(E(:));
end
Ea = Ea/nseeds; Em = Em/nseeds; Etot = Etot/nseeds;
fprintf('total DD energy %.4g\n', Etot);
fprintf('\nFULL m profile (0-based index : energy):\n');
for m0 = 1:32:256
    fprintf('  m=%3d..%3d : %s\n', m0-1, min(m0+30,256)-1, sprintf('%.4g ', Em(m0:min(m0+31,256))));
end
fprintf('\nFULL a profile:\n');
for a0 = 1:32:128
    fprintf('  a=%3d..%3d : %s\n', a0-1, min(a0+31,128)-1, sprintf('%.4g ', Ea(a0:min(a0+31,128))));
end
cum = cumsum(Em)/sum(Em);
cumA = cumsum(Ea)/sum(Ea);
fprintf('\nm cumulative energy: m=35->%.4f m=40->%.4f m=45->%.4f m=50->%.4f m=55->%.4f m=60->%.4f m=70->%.4f\n', ...
    cum(36), cum(41), cum(46), cum(51), cum(56), cum(61), cum(71));
fprintf('a cumulative energy: a=50->%.4f a=60->%.4f a=77->%.4f\n', ...
    cumA(51), cumA(61), cumA(78));

% ------------------------------------------- joint (k,lag) truncation -----
blocks = { [50 77 30 52], [50 77 34 58], [50 77 36 60], [53 74 36 58] };
Krange   = [3 5 6 8 13 20 40];
lagRange = [7 10 13 18 24];
fprintf('\n%-16s %-4s %-6s %-11s %-11s %-11s %-10s\n', ...
    'block(a0,a1,m0,m1)','K','lagmax','relresid','e_power','e/noise30','keptE');
res_rows = [];
for bb = 1:numel(blocks)
    B = blocks{bb};
    [oa, om] = ndgrid(B(1):B(2), B(3):B(4));
    obsIdx = sub2ind([C.N C.M], oa(:), om(:));
    for kk = 1:numel(Krange)
        for ll = 1:numel(lagRange)
            K = Krange(kk); LM = lagRange(ll);
            acc = zeros(5,1);
            for ii = 1:nseeds
                L = ep5_link(C, Xdd, seeds(ii));
                allh = L.allh; ns = L.ns; nl = L.nl; tx = L.tx;
                ks = ep5_signed_k(ns);
                keepk = abs(ks) <= K;
                keepl = false(nl,1); keepl(1:min(LM+1,nl)) = true;
                allh_comp = allh; allh_comp(keepk,:) = 0; allh_comp(:,~keepl) = 0;
                g_omit = ifft(allh_comp*ns, [], 1);
                y_omit = complex(zeros(ns,1));
                for il = 1:nl
                    lag = il-1;
                    if lag < ns
                        y_omit(lag+1:end) = y_omit(lag+1:end) + g_omit(lag+1:end,il).*tx(1:end-lag);
                    end
                end
                e = ep5_rx_obs(y_omit, C, obsIdx);
                yClean = L.Ydd(obsIdx);
                a_o = abs(allh_comp); a_t = abs(allh);
                acc = acc + [norm(e)/max(norm(yClean),eps); mean(abs(e).^2); ...
                             mean(abs(yClean).^2); ...
                             sum(a_o(:).^2)/max(sum(a_t(:).^2),eps); 0];
            end
            acc = acc/nseeds;
            fprintf('%-16s %-4d %-6d %-11.3e %-11.3e %-11.3e %-10.6f\n', ...
                sprintf('%d,%d,%d,%d',B(1),B(2),B(3),B(4)), K, LM, ...
                acc(1), acc(2), acc(2)/C.sigma2_30dB, 1-acc(4));
            res_rows = [res_rows; B(1), B(2), B(3), B(4), numel(obsIdx), K, LM, ...
                        acc(1), acc(2), acc(2)/C.sigma2_30dB, 1-acc(4)];
        end
    end
end
T = array2table(res_rows, 'VariableNames', ...
    {'a0','a1','m0','m1','P','K','lag_max','rel_resid','e_power', ...
     'e_over_noise30','kept_energy_fraction'});
writetable(T, fullfile(outdir, sprintf('diag_joint_%s.csv', stage)));
diary off;
end

% ================================================================ helper ===
function ks = ep5_signed_k(ns)
ks = mod((0:ns-1)' + ns/2, ns) - ns/2;
end

function Y = ep5_rx_obs(rx, C, obsIdx)
r  = reshape(rx, C.M+C.cp, C.N);
rdt = r(C.cp+1:end, :).';
Ydd = fft(rdt, [], 1)/sqrt(C.N);
Y = Ydd(obsIdx);
end
