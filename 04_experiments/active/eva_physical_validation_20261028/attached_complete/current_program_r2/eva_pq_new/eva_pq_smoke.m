function report = eva_pq_smoke()
% Contract checks without touching R2's frozen tests/protocol.
C=eva_pq_config();
G=eva_pq_geom(C);
assert(G.P==128 && G.Q==182 && G.P<G.Q);
assert(isequal(size(G.A),[128 182]));
assert(size(G.E_delay,1)==13*13);
assert(size(G.E_doppler,1)==12*14);
assert(norm(eva_pq_otfs_rx(eva_pq_otfs_tx(G.pilot_Xdd,C),C)-G.pilot_Xdd,'fro') ...
    < 1e-10*max(norm(G.pilot_Xdd,'fro'),eps), 'EVA:ZAK_ROUNDTRIP');
% Exact basis contract: random in-window h -> A*h == observed response.
rs=RandStream('mt19937ar','Seed',731);
hTest=(randn(rs,G.Q,1)+1i*randn(rs,G.Q,1))/sqrt(2*G.Q);
ns=numel(G.tx); n=(0:ns-1).';
yPhys=complex(zeros(ns,1));
for q=1:G.Q
    lag=G.cl(q);
    delayWave=[zeros(lag,1);G.tx(1:end-lag)];
    yPhys=yPhys+hTest(q)*delayWave.*exp(1i*2*pi*G.ck(q)*n/ns);
end
Ydd=eva_pq_otfs_rx(yPhys,C);
err=norm(Ydd(G.obsIndex)-G.A*hTest)/max(norm(G.A*hTest),eps);
assert(err<1e-10,'EVA:PHI_BASIS','A cannot represent the designed DD basis');
CASE=eva_pq_case(C,G,C.channel_seeds(1),15,C.noise_seed_base);
assert(CASE.diag.physical_reconstruction_error<1e-7);
assert(isequal(size(CASE.Y),[G.P 1]));
% beta=0 must exactly degenerate to independent BG.
BG=eva_pq_estimate(CASE.Y,CASE.sigma2,G,C,'BG');
Cbeta=C; Cbeta.beta_iso=0;
ISOzero=eva_pq_estimate(CASE.Y,CASE.sigma2,G,Cbeta,'IsoMRF');
deg=norm(BG.h_hat-ISOzero.h_hat)/max(norm(BG.h_hat),eps);
assert(deg<1e-9,'EVA:BETA0','Zero-coupling Ising does not match BG');
report=struct('P',G.P,'Q',G.Q,'Phi_condition',G.condition, ...
  'Phi_basis_error',err,'physical_reconstruction_error', ...
  CASE.diag.physical_reconstruction_error, ...
  'window_energy',CASE.diag.window_energy, ...
  'model_residual',CASE.diag.model_resid,'beta0_vs_BG',deg);
disp(report);
end
