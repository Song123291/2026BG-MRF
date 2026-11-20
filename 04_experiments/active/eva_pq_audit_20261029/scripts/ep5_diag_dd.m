function ep5_diag_dd()
% EP5_DIAG_DD -- settle the DD-grid axis semantics empirically.
%
% Questions this answers, all from the PHYSICAL chain (not from code reading):
%   Q1  Which DD axis is the DELAY axis and which is the DOPPLER axis?
%       -> compare the energy profile of the response to a single unit pilot
%          along dim-1 (a) and dim-2 (m).  The delay profile must be a peak
%          of width ~10 samples around the EVA mean delay (~3.8 samples);
%          the Doppler profile must be a peak of width ~3 bins around
%          fd*dnu^-1 = 2.77 bins.
%   Q2  What is the DD shift law?  Is the response to a pilot moved by
%       (da,dm) a pure circular shift of the reference response, and if so
%       what phase twist multiplies it?
%   Q3  Does the OTFS DD convolution model  y = A*h  close?  i.e. with
%       h = the DD channel taken from the reference response and A the
%       shift+twist dictionary, is the residual e tiny for a general pilot?
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
N = C.N; M = C.M;
seed = 261029001;

a0 = 20; m0 = 128;          % reference pilot cell
Xref = complex(zeros(N,M)); Xref(a0,m0) = 1;
L = ep5_link(C, Xref, seed);
Y = L.Ydd;

fprintf('\n=== Q1: profiles of the response to a unit pilot at (a=%d,m=%d) ===\n', a0, m0);
fprintf('total received energy ||Y||^2 = %.8e   (pilot energy = 1)\n', sum(abs(Y(:)).^2));

profA = sum(abs(Y).^2, 2);   % energy per dim-1 index (a)
profM = sum(abs(Y).^2, 1);   % energy per dim-2 index (m)
[~, iAmax] = max(profA); [~, iMmax] = max(profM);
fprintf('dim-1 (a): peak at a=%d, total=%.6e, effective taps=%d\n', ...
    iAmax, sum(profA), sum(profA>0.1*max(profA)));
fprintf('dim-2 (m): peak at m=%d, total=%.6e, effective cols=%d\n', ...
    iMmax, sum(profM), sum(profM>0.1*max(profM)));
fprintf('\n dim-1 (a) profile, a=%d..%d (energy x1e3):\n', a0-2, a0+14);
fprintf('  ');
for ia = a0-2:a0+14
    fprintf('%7.3f', profA(ia)*1e3);
end
fprintf('\n');
fprintf('\n dim-2 (m) profile, m=%d..%d (energy x1e3):\n', m0-14, m0+14);
fprintf('  ');
for im = m0-14:m0+14
    fprintf('%7.3f', profM(im)*1e3);
end
fprintf('\n');
fprintf('  (Doppler expectation: fd=%.4f Hz, dnu=%.4f Hz -> %.4f bins)\n', ...
    C.fd, C.dnu_bin, C.fd/C.dnu_bin);
fprintf('  (Delay expectation: EVA mean delay ~ %.2f samples)\n', ...
    sum(C.path_delay_ns.*10.^(C.path_power_db/10))/sum(10.^(C.path_power_db/10))*1e-9*C.Fs);

% ---------------------------------------------------------------- Q2 ------
fprintf('\n=== Q2: shift law ===\n');
shifts = [0 1; 1 0; 0 2; 2 0; 0 -1; -1 0];
for kk = 1:size(shifts,1)
    da = shifts(kk,1); dm = shifts(kk,2);
    Xs = complex(zeros(N,M)); Xs(mod(a0+da-1,N)+1, mod(m0+dm-1,M)+1) = 1;
    Ls = ep5_link(C, Xs, seed);
    Ys = Ls.Ydd;
    % circular shift of the reference response by (da,dm) in the DD grid
    Ysft = circshift(Y, [da dm]);
    r = sum(Ys(:).*conj(Ysft(:))) / max(sqrt(sum(abs(Ys(:)).^2)*sum(abs(Ysft(:)).^2)), eps);
    ang = angle(r);
    resid = norm(Ys(:) - exp(1i*ang)*Ysft(:))/norm(Ys(:));
    fprintf('  shift (da=%+d,dm=%+d): |corr|=%.10f  phase=%+.8f rad (%+.4f deg)  rel resid=%.3e\n', ...
        da, dm, abs(r), ang, ang*180/pi, resid);
end

% ------------------------------------------------------- Q3: DD model ------
fprintf('\n=== Q3: does y = A*h close for a general pilot? ===\n');
% Take the reference response as the DD channel h(ell,kappa) with the pilot
% at the origin:  h(ell,kappa) := Y(mod(a0+ell-1,N)+1, mod(m0+kappa-1,M)+1)
% Then A[(ell,kappa),(ell',kappa')] = h(kappa-kappa', ell-ell') * twist,
% with the twist measured above (exp(+j*phase*da*dm) form to be confirmed).
% Here: test the pure-shift hypothesis with a random QPSK pilot pattern.
Hgrid = circshift(Y, [-(a0-1), -(m0-1)]);   % Hgrid(ell+1,kappa+1) = resp at (a0+ell,m0+kappa)

% measure the twist law from a diagonal shift (da=1,dm=1)
Xdd1 = complex(zeros(N,M)); Xdd1(mod(a0+1-1,N)+1, mod(m0+1-1,M)+1) = 1;
Yd1 = ep5_link(C, Xdd1, seed).Ydd;
Yshift = circshift(Y, [1 1]);
r11 = sum(Yd1(:).*conj(Yshift(:))) / max(sqrt(sum(abs(Yd1(:)).^2)*sum(abs(Yshift(:)).^2)), eps);
tw11 = angle(r11);
fprintf('  diagonal shift (da=1,dm=1): phase=%+.10f rad -> twist(1,1)=exp(j*%+.8f)\n', tw11, tw11);
phaseShift = tw11;
% Build the dictionary for a QPSK pilot pattern over a block of DD cells
% and measure the residual.
blkA = 20:32; blkM = 120:136;
rsP = RandStream('mt19937ar','Seed',424242);
ph = randi(rsP, [0 3], numel(blkA), numel(blkM));
Xp = complex(zeros(N,M));
for ia = 1:numel(blkA)
    for im = 1:numel(blkM)
        Xp(blkA(ia), blkM(im)) = exp(1i*(pi/4 + pi/2*ph(ia,im)));
    end
end
Lp = ep5_link(C, Xp, seed);
Yp = Lp.Ydd;

% Candidate nodes: delay index ell = 0..12, Doppler index kappa = -16..16
Kv = 16; Lmax = 12;
kk = -Kv:Kv; ll = 0:Lmax;
[Kq, Lq] = ndgrid(kk, ll);          % 33 x 13 ; Kq slow, Lq fast
Q = numel(Kq);
% Observation: DD cells (a0+ell, m0+kappa) for the candidate grid
[oa, om] = ndgrid(0:Lmax, -Kv:Kv);
obsA = mod(a0+oa-1, N)+1; obsM = mod(m0+om-1, M)+1;
P = numel(oa);
% dictionary A[(obs),(q)] with the pure-shift model and twist
A = complex(zeros(P,Q));
for q = 1:Q
    kq = Kq(q); lq = Lq(q);
    % column q describes the response produced by a pilot at node (lq,kq):
    %   Y(ell,kappa) = H(ell-lq, kappa-kq) * twist
    Hcol = circshift(Hgrid, [-(lq), -(kq)]);
    tw = exp(1i*phaseShift*(lq)*(kq));
    A(:,q) = Hcol(sub2ind([N M], obsA, obsM)) .* tw;
end
% truth: the DD channel coefficients at the candidate nodes
hvec = complex(zeros(Q,1));
for q = 1:Q
    lq = Lq(q); kq = Kq(q);
    hvec(q) = Hgrid(mod(lq,N)+1, mod(kq,M)+1) * exp(-1i*phaseShift*0);   % origin node has no twist
end
% Ypred: the model  Y(obs) = sum_q Xp(node_q) * A(:,q)   (the channel is unknown here,
% so instead we use the reference: A already encodes h.  The consistency test is
% instead: does A applied to the CHANNEL give the observed Y for a pilot? )
% -> For a pure channel (no separate X), the observation for a pilot pattern is
%    Y = sum_q Xp_q * col_q(h).  We must test with the TRUE h (the channel),
%    which is the pilot-independent part.  Therefore:
%      1. build A from Hgrid (the channel estimate) -- but Hgrid was measured
%         WITH the reference pilot, so it already contains the pilot's own
%         contribution (the k=0,ell=0 term).
%      2. The correct test:  A(:,q) must equal the response to a unit pilot at
%         node q, i.e. the response measured with a unit pilot at node q.
%         Compare A(:,q) against a directly measured response for a few q.
fprintf('  (direct per-node verification for a few nodes)\n');
testq = [1, 17, 100, 250, 429];
for q = testq
    lq = Lq(q); kq = Kq(q);
    Xq = complex(zeros(N,M)); Xq(mod(a0+lq-1,N)+1, mod(m0+kq-1,M)+1) = 1;
    Yq = ep5_link(C, Xq, seed).Ydd;
    Yq_obs = Yq(sub2ind([N M], obsA, obsM));
    err = norm(Yq_obs - A(:,q))/max(norm(Yq_obs),eps);
    fprintf('    q=%3d (ell=%2d,kappa=%+3d): rel err of A(:,q) vs measured = %.3e\n', ...
        q, lq, kq, err);
end
end
