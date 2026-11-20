function ep5_seed_check()
% EP5_SEED_CHECK -- does the channel realisation actually change with the seed?
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));

seeds = C.dev_chan_seeds(1:4);
Y = cell(1, numel(seeds));
for ii = 1:numel(seeds)
    L = ep5_link(C, Xdd, seeds(ii));
    Y{ii} = L.Ydd;
    fprintf('seed %d : ||Y||^2 = %.10f ; pathGains(1,1) = %.6e+%.6ei ; max|allh| = %.6e\n', ...
        seeds(ii), sum(abs(L.Ydd(:)).^2), real(L.pathGains(1,1)), imag(L.pathGains(1,1)), ...
        max(abs(L.allh(:))));
end
for ii = 2:numel(seeds)
    fprintf('rel diff ||Y(1)-Y(%d)||/||Y(1)|| = %.6e\n', ii, ...
        norm(Y{ii}(:)-Y{1}(:))/norm(Y{1}(:)));
end
end
