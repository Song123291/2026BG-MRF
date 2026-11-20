function Xdd = ep5_pilot_band(C, seed, band)
% EP5_PILOT_BAND -- dense pilot confined to the central DD-Doppler band.
%
%   band : number of occupied DD-Doppler cells (dim2), centred on M/2.
%          dim1 (all N rows) is always occupied.
%
% The pilot is scaled so that every OCCUPIED DD cell carries UNIT symbol
% power (the task's "fixed symbol power 1" convention, identical to the
% full-grid pilot).  The frame's average transmit power is therefore
% N*band/ns = band/M; this is recorded, never silently renormalised.
%
% Rationale: the physical EVA channel has a continuous Jakes Doppler spectrum,
% so a full-grid pilot injects energy at Doppler frequencies where the channel
% has (leakage) energy that no finite candidate grid can represent.  Confining
% the pilot band suppresses exactly that part of the model error.
%
% 2026-10-29
rs = RandStream('mt19937ar', 'Seed', seed);
n  = C.N*C.M;
ph = floor(4*rand(rs, n, 1))/2;
Xfull = reshape(exp(1i*2*pi*ph), C.N, C.M);
c0 = floor(C.M/2);
lo = c0 - floor(band/2);
cols = lo + (0:band-1);
assert(all(cols >= 1 & cols <= C.M), 'EP5:BAND_RANGE');
Xdd = complex(zeros(C.N, C.M));
Xdd(:,cols) = Xfull(:,cols);
assert(all(all(abs(abs(Xdd(:,cols))-1) < 1e-12)), 'EP5:BAND_MOD');
end
