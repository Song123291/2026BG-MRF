function ep5_dbg1()
% Minimal bisect of the energy-map stage.
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
pilot_a0 = 50; pilot_a1 = 77; pilot_m0 = 28; pilot_m1 = 50;
rsP = RandStream('mt19937ar','Seed',C.pilot_seed);
Xdd = complex(zeros(C.N, C.M));
ph = randi(rsP, [0 3], (pilot_a1-pilot_a0+1), (pilot_m1-pilot_m0+1));
Xdd(pilot_a0:pilot_a1, pilot_m0:pilot_m1) = exp(1i*(pi/4 + pi/2*ph));
fprintf('A: pilots ok, nnz=%d\n', nnz(Xdd));

seeds = C.dev_chan_seeds(1:3);
L = ep5_link(C, Xdd, seeds(1));
fprintf('B: link ok ns=%d nl=%d\n', L.ns, L.nl);

E = abs(L.Ydd).^2;
fprintf('C: E size %dx%d\n', size(E,1), size(E,2));
Ea = sum(E,2); Em = sum(E,1);
fprintf('D: Ea %dx%d  Em %dx%d\n', size(Ea,1), size(Ea,2), size(Em,1), size(Em,2));

ap = mean(abs(L.allh).^2, 1);
fprintf('E: ap %dx%d\n', size(ap,1), size(ap,2));

kk_idx = mod((0:L.ns-1)' - (L.ns/2), L.ns);
fprintf('F: kk_idx %dx%d  nkeep=%d\n', size(kk_idx,1), size(kk_idx,2), sum(abs(kk_idx)<=6));
kb = L.allh(abs(kk_idx) <= 6, :);
fprintf('G: kb %dx%d\n', size(kb,1), size(kb,2));
kp = mean(abs(kb).^2, 2);
fprintf('H: kp %dx%d\n', size(kp,1), size(kp,2));
kProf = zeros(1, 13);
kProf = kProf + reshape(kp, 1, []);
fprintf('I: kProf %dx%d\n', size(kProf,1), size(kProf,2));
lagProf = zeros(1,25);
lagProf = lagProf + ap(1:min(25,numel(ap)));
fprintf('J: lagProf %dx%d\n', size(lagProf,1), size(lagProf,2));
fprintf('K: m profile first 41: %s\n', sprintf('%.3g ', Em(1:41)));
fprintf('L: a profile 49..81: %s\n', sprintf('%.3g ', Ea(49:81)));
fprintf('M: lag profile: %s\n', sprintf('%.3e ', lagProf));
fprintf('N: k profile: %s\n', sprintf('%.3e ', kProf));
end
