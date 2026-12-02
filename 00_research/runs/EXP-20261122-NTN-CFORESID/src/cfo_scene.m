function S = cfo_scene(C, case_id, snr, cond)
%CFO_SCENE -- THE NTN SCENE UNDER A RESIDUAL PUBLIC-DOPPLER COMPENSATION.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% ---------------------------------------------------------------------
% THE MODEL (CARD Sec.3)
% ---------------------------------------------------------------------
% THE RECEIVER COMPENSATES THE PUBLIC SATELLITE DOPPLER (f_sat) AT THE
% RECEIVER. UNDER THE PARENT ROUND's IDEAL_CFO CONDITION THE COMPENSATION
% IS PERFECT (f_hat = f_sat), SO EVERY RAY's DOPPLER IN THE RECEIVER's
% FRAME IS ITS **LOCAL** DOPPLER nu_local(p) (THE SATELLITE's MOTION IS
% NOT IN THE PER-RAY DOPPLER AT ALL -- SEE THE SOURCE ROUND's ns_doppler.m:
% IT COMPUTES ONLY THE UE's PROJECTION).
%
% A RESIDUAL df MEANS THE RECEIVER UNDER-COMPENSATES BY df, SO EVERY RAY
% APPEARS, IN THE RECEIVER's FRAME, AT
%
%     nu_resid(p) = nu_local(p) + df .
%
% ON THE RECEIVER's INTEGER DOPPLER GRID (SPACING dnu = df_Hz/N) THAT IS
% THE FRACTIONAL POSITION
%
%     f(p) = nu_resid(p)/dnu = n_exact(p) + df/dnu ,
%
% AND THE PATH-GAIN MAP MUST BE RE-QUANTISED THERE. TWO QUANTISATION
% MODELS ARE IMPLEMENTED:
%
%   'snap'  THE NEAREST-BIN RULE (round(), THE PARENT's OWN RULE). THE
%           PATH MOVES TO THE NEAREST DOPPLER BIN. THE RULE IS DISCONTINUOUS
%           IN df: A PATH JUMPS BY ONE FULL BIN WHEN df CROSSES A BOUNDARY.
%   'split' THE ENERGY-PRESERVING FRACTIONAL-BIN SPLIT: THE PATH's GAIN IS
%           SPLIT AS g*sqrt(1-frac) AND g*sqrt(frac) OVER THE TWO
%           ADJACENT BINS (frac IS THE FRACTIONAL PART OF f). THE ENERGY
%           IS EXACTLY PRESERVED, SO THE SNR IS UNCHANGED, AND THE RULE
%           IS CONTINUOUS IN df.
%
% ---------------------------------------------------------------------
% WHAT IS *NOT* CHANGED (AND WHY THAT IS THE POINT)
% ---------------------------------------------------------------------
% THE CHANNEL OF RECORD -- THE IDEAL (df = 0) PATH-GAIN MAP -- IS **NOT**
% CHANGED. IT IS THE REGISTERED TRUTH OF THE PARENT ROUND. THE
% ESTIMATOR IS TOLD NOTHING ABOUT df: IT RECEIVES THE OBSERVATION OF THE
% DISPLACED CHANNEL AND IS SCORED AGAINST THE CHANNEL OF RECORD. SO THE
% ROUND MEASURES EXACTLY WHAT A GRID-BASED OTFS ESTIMATOR EXPERIENCES WHEN
% THE PUBLIC-DOPPLER COMPENSATION IS NOT PERFECT: **THE REPORTED CHANNEL
% IS DISPLACED RELATIVE TO THE TRUE CHANNEL BY df/dnu DOPPLER BINS.**
%
% ---------------------------------------------------------------------
% THE NOISE IS THE PARENT's NOISE, BIT FOR BIT
% ---------------------------------------------------------------------
% THE NOISE VECTOR DEPENDS ONLY ON {A, THE SEED, P, Q} -- NOT ON THE
% CONDITION. IT IS TAKEN FROM THE PARENT's SCENE **AS IS** (S.noise), NOT
% RE-DRAWN, SO EVERY CONDITION SEES **THE SAME NOISE REALISATION**:
% THE CONDITION SWEEP IS A STRICT PAIRED COMPARISON (COMMON RANDOM
% NUMBERS) AND ONLY THE SIGNAL CHANGES. THE NOISE HASH IS DELIVERED IN THE
% DIAGNOSTIC TABLE SO THAT THE PROPERTY IS CHECKABLE FROM THE FILES.
%
% ---------------------------------------------------------------------
% THE ZERO-RESIDUAL PATH IS VERBATIM
% ---------------------------------------------------------------------
% FOR df == 0 WITH THE 'snap' MODEL THE PARENT's nt6_scene_ntn() IS CALLED
% AND ITS OUTPUT IS RETURNED **UNTOUCHED**, SO CONDITION A REPRODUCES THE
% PARENT's DELIVERY BIT FOR BIT (GATE G1).
S = nt6_scene_ntn(C,case_id,snr);

T = C.ntn;
np = numel(S.paths);
d_bin = S.d_bin;

% ---- THE RESIDUAL OF THIS SLOT -----------------------------------------
df_hz = 0;
if strcmp(cond.kind,'random')
    rs = RandStream(C.tdlc.rng_algorithm,'Seed',S.seed_noise + C.cfo.random_seed_offset);
    u = rand(rs,1,1);
    df_hz = (2*u-1)*cond.E_hz;
else
    df_hz = cond.df_hz;
end

S.cfo_cond       = cond.id;
S.cfo_kind       = cond.kind;
S.cfo_model      = cond.model;
S.cfo_df_hz      = df_hz;
S.cfo_E_hz       = cond.E_hz;
S.cfo_dnu_Hz     = T.dnu_Hz;
S.cfo_noise_sha  = nt6_sha_num(S.noise);
S.cfo_y_sha      = nt6_sha_num(S.y);

if df_hz == 0 && strcmp(cond.model,'snap')
    % THE CONTROL: THE PARENT's SCENE, VERBATIM.
    S.cfo_n_moved = 0;
    S.cfo_energy_moved_frac = 0;
    S.cfo_frac_bins = zeros(np,1);
    S.cfo_n_bins = S.n_bin;
    S.H_path_grid_d = S.H_path_grid;
    S.h_displaced = S.h;
    S.cfo_floor_ideal = local_floor(S.G, S.H_path_grid, S.H_path_grid);
    S.cfo_floor_displaced = S.cfo_floor_ideal;
    S.cfo_energy_total = sum(abs(S.H_path_grid(:)).^2);
    return;
end

% ---- THE FRACTIONAL DOPPLER POSITION UNDER THE RESIDUAL ----------------
n_exact = zeros(np,1);
for p = 1:np
    n_exact(p) = S.paths(p).doppler_hz/T.dnu_Hz;
end
f_pos = n_exact + df_hz/T.dnu_Hz;

% ---- THE DISPLACED PATH-GAIN MAP ---------------------------------------
Hpg_d = complex(zeros(T.N,T.M));
n_new = zeros(np,1);
frac_bins = zeros(np,1);
n_moved = 0;
e_moved = 0;
e_total = 0;
for p = 1:np
    g = S.paths(p).gain;
    e_total = e_total + abs(g)^2;
    c = d_bin(p)+1;
    if strcmp(cond.model,'snap')
        n_new(p) = round(f_pos(p));
        frac_bins(p) = f_pos(p) - floor(f_pos(p));
        r = mod(n_new(p),T.N)+1;
        Hpg_d(r,c) = Hpg_d(r,c) + g;
        if n_new(p) ~= S.n_bin(p)
            n_moved = n_moved + 1;
            e_moved = e_moved + abs(g)^2;
        end
    else
        b = floor(f_pos(p));
        fr = f_pos(p) - b;
        frac_bins(p) = fr;
        n_new(p) = b;
        r0 = mod(b,T.N)+1;
        r1 = mod(b+1,T.N)+1;
        Hpg_d(r0,c) = Hpg_d(r0,c) + g*sqrt(1-fr);
        Hpg_d(r1,c) = Hpg_d(r1,c) + g*sqrt(fr);
        if fr > 0
            n_moved = n_moved + 1;
            e_moved = e_moved + abs(g)^2;
        end
    end
end

G = S.G;
h_d = Hpg_d(G.hidx);
assert(numel(h_d)==G.Q,'CFO:SCENE','the displaced truth has the wrong length');
assert(all(isfinite(h_d(:))),'CFO:SCENE','the displaced truth is not finite');

% ---- THE OBSERVATION ----------------------------------------------------
% THE SIGNAL COMES FROM THE DISPLACED MAP; THE NOISE IS **THE PARENT's
% NOISE, REUSED BIT FOR BIT** (SEE THE HEADER). tau IS THE PARENT's tau:
% THE REGISTERED PROTOCOL DERIVES IT FROM THE CHANNEL OF RECORD's ENERGY,
% AND THE DISPLACEMENT LEAVES THAT ENERGY ALMOST UNCHANGED.
y = S.A*h_d + S.noise;
tau = S.tau;

S.y = y;
S.tau = tau;
S.y_ideal = S.A*h_d;        % THE MODEL-EXACT OBSERVATION OF THE DISPLACED MAP
S.rel_noise_energy = (sum(abs(S.noise).^2)/max(sum(abs(S.y).^2),realmin));
S.cfo_noise_sha = nt6_sha_num(S.noise);
S.cfo_y_sha = nt6_sha_num(S.y);

S.H_path_grid_d = Hpg_d;
S.h_displaced = h_d;
S.cfo_n_moved = n_moved;
S.cfo_energy_moved_frac = e_moved/max(e_total,realmin);
S.cfo_frac_bins = frac_bins;
S.cfo_n_bins = n_new;

S.cfo_energy_total = sum(abs(S.H_path_grid(:)).^2);
S.cfo_floor_ideal = local_floor(G, S.H_path_grid, S.H_path_grid);
S.cfo_floor_displaced = local_floor(G, Hpg_d, S.H_path_grid);
end
% ------------------------------------------------------------------------
function f = local_floor(G, Hmap, Htrue)
% THE NMSE THAT A **PERFECT** ESTIMATOR OF THE MAP Hmap (RESTRICTED TO THE
% CANDIDATE CELLS) WOULD OBTAIN WHEN IT IS SCORED AGAINST THE CHANNEL OF
% RECORD Htrue (THE FULL GRID). IT IS THE GRID-MISALIGNMENT FLOOR.
HH = zeros(G.N,G.M);
HH(G.hidx) = Hmap(G.hidx);
f = norm(HH(:)-Htrue(:))^2/max(norm(Htrue(:))^2,realmin);
end
